import '../../models/channel_attempt.dart';
import '../../models/sos_packet.dart';
import 'comm_channel.dart';
import 'demo_controls.dart';
import 'dtn_channel.dart';
import 'internet_channel.dart';
import 'simulated_channel.dart';
import 'sms_channel.dart';

/// The Communication Resilience Layer — Aegis's core innovation.
///
/// Rather than relying on a single transport, it walks an ordered chain of
/// channels and keeps trying until the packet gets through, always falling
/// back to DTN store-and-forward so a signal is never simply dropped.
///
/// It emits a live [ChannelAttempt] list via [onUpdate] so the hidden command
/// center can visualise the cascade in real time.
class CommResilienceLayer {
  CommResilienceLayer._();
  static final CommResilienceLayer instance = CommResilienceLayer._();

  /// Channels in default priority order. DTN is always last (the safety net).
  final List<CommChannel> _chain = [
    InternetChannel(),
    SmsChannel(),
    SimulatedChannel(ChannelType.mesh),
    SimulatedChannel(ChannelType.lora),
    SimulatedChannel(ChannelType.ultrasonic),
    SimulatedChannel(ChannelType.satellite),
    DtnChannel(),
  ];

  /// Attempts delivery across the chain. Returns the full attempt log.
  ///
  /// [stopOnFirstSuccess] = true (default) stops at the first live channel
  /// that delivers, but DTN is always engaged at the end if nothing live got
  /// through. Set false for "redundant broadcast" (try every channel).
  Future<List<ChannelAttempt>> deliver(
    SosPacket packet, {
    bool stopOnFirstSuccess = true,
    void Function(List<ChannelAttempt> attempts)? onUpdate,
  }) async {
    final attempts = _chain
        .map((c) => ChannelAttempt(
              channel: c.type,
              status: AttemptStatus.pending,
              updatedAt: _now(),
            ))
        .toList();

    void emit() => onUpdate?.call(attempts);
    emit();

    // PRIMARY channels (Internet + SMS) ALWAYS fire — they reach different
    // recipients (cloud dashboard vs. the contacts' phones), so SMS must never
    // be skipped just because the cloud write succeeded.
    // FALLBACK channels (mesh/LoRa/ultrasonic/satellite) only engage if BOTH
    // primaries fail. DTN (store-and-forward) is the final safety net, used
    // only if nothing else got through.
    bool primaryDelivered = false;
    bool fallbackDelivered = false;

    bool isPrimary(ChannelType t) =>
        t == ChannelType.internet || t == ChannelType.sms;

    for (var i = 0; i < _chain.length; i++) {
      final channel = _chain[i];
      final attempt = attempts[i];
      final primary = isPrimary(channel.type);

      // Fallback channels are skipped once anything has already delivered.
      if (!primary && (primaryDelivered || fallbackDelivered)) {
        attempt.status = AttemptStatus.skipped;
        attempt.detail = "Skipped — already delivered";
        attempt.updatedAt = _now();
        emit();
        continue;
      }

      // Honour demo blackout toggles for the real channels.
      if ((channel.type == ChannelType.internet &&
              DemoControls.instance.blackoutInternet) ||
          (channel.type == ChannelType.sms &&
              DemoControls.instance.blackoutSms)) {
        attempt.status = AttemptStatus.failed;
        attempt.detail = "Unavailable (simulated blackout)";
        attempt.updatedAt = _now();
        emit();
        continue;
      }

      attempt.status = AttemptStatus.trying;
      attempt.detail = "Trying ${channel.type.label}…";
      attempt.updatedAt = _now();
      emit();

      final available = await channel.isAvailable();
      if (!available) {
        attempt.status = AttemptStatus.failed;
        attempt.detail = "Channel unavailable";
        attempt.updatedAt = _now();
        emit();
        continue;
      }

      final result = await channel.send(packet);
      attempt.detail = result.detail;
      attempt.updatedAt = _now();

      if (result.success) {
        attempt.status = AttemptStatus.success;
        if (primary) {
          primaryDelivered = true;
        } else {
          fallbackDelivered = true;
        }
      } else if (result.queued) {
        attempt.status = AttemptStatus.queued;
      } else {
        attempt.status = AttemptStatus.failed;
      }
      emit();
    }

    return attempts;
  }

  DateTime _now() => DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch);
}
