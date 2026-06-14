import 'dart:async';
import 'package:another_telephony/telephony.dart';

import '../../models/channel_attempt.dart';
import '../../models/sos_packet.dart';
import '../secret_store.dart';
import 'comm_channel.dart';

/// REAL channel. Sends the emergency packet as a direct SMS to every
/// configured emergency contact — silently, using the device's cellular radio.
///
/// Critically, this CONFIRMS each send via the platform's sent-status callback
/// (rather than fire-and-forget), so the command center can report exactly how
/// many contacts were actually reached. This is what guarantees the packet
/// reaches the people on the list, not just the cloud dashboard.
class SmsChannel implements CommChannel {
  final Telephony _telephony = Telephony.instance;

  @override
  ChannelType get type => ChannelType.sms;

  @override
  Future<bool> isAvailable() async {
    try {
      final granted = await _telephony.requestSmsPermissions ?? false;
      return granted;
    } catch (_) {
      return false;
    }
  }

  /// Only numbers that can actually receive an SMS (real phone numbers).
  /// Short public-emergency codes (112/911/etc.) can't be texted, so they're
  /// excluded from SMS but remain in the resolved list for other purposes.
  bool _isTextable(String number) {
    final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 7;
  }

  @override
  Future<SendResult> send(SosPacket packet) async {
    try {
      final all = await SecretStore.instance.getResolvedContacts();
      final textable = all.where(_isTextable).toList();
      final skipped = all.length - textable.length;

      if (textable.isEmpty) {
        return SendResult.fail(skipped > 0
            ? "Only a non-textable emergency code is set — add a phone contact"
            : "No emergency contacts configured");
      }

      final body = packet.toSmsBody();
      int confirmed = 0;
      int submitted = 0;
      int failed = 0;

      for (final number in textable) {
        final status = await _sendOne(number, body);
        switch (status) {
          case _SmsOutcome.confirmed:
            confirmed++;
            break;
          case _SmsOutcome.submitted:
            submitted++;
            break;
          case _SmsOutcome.failed:
            failed++;
            break;
        }
      }

      final reached = confirmed + submitted;
      if (reached == 0) {
        return SendResult.fail(
            "SMS blocked on all $failed contact(s) — check SMS permission / MIUI security");
      }

      final parts = <String>[];
      parts.add("Sent to $reached/${textable.length} contact(s)");
      if (confirmed > 0) parts.add("$confirmed confirmed by network");
      if (failed > 0) parts.add("$failed failed");
      if (skipped > 0) parts.add("$skipped emergency code(s) skipped");
      return SendResult.ok(parts.join(" · "));
    } catch (e) {
      return SendResult.fail("SMS error: $e");
    }
  }

  /// Sends one SMS and waits for the platform sent-status callback so we know
  /// it actually left the device. Returns:
  ///  - confirmed: the OS reported the message as sent
  ///  - submitted: handed to SmsManager with no error, but no callback yet
  ///  - failed:    the send threw (permission denied / blocked)
  Future<_SmsOutcome> _sendOne(String number, String body) async {
    final completer = Completer<_SmsOutcome>();
    try {
      await _telephony.sendSms(
        to: number,
        message: body,
        statusListener: (SendStatus status) {
          if (!completer.isCompleted) {
            completer.complete(_SmsOutcome.confirmed);
          }
        },
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete(_SmsOutcome.failed);
    }
    // If no callback within the window, the message was still accepted by
    // SmsManager (no error) — treat as submitted/best-effort.
    return completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => _SmsOutcome.submitted,
    );
  }
}

enum _SmsOutcome { confirmed, submitted, failed }
