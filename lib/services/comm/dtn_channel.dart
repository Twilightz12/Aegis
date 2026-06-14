import 'dart:convert';
import '../../models/channel_attempt.dart';
import '../../models/sos_packet.dart';
import '../secret_store.dart';
import 'comm_channel.dart';

/// REAL channel (last resort). Delay-Tolerant Networking: when every live
/// pathway fails, the compact packet is persisted to a local store-and-forward
/// queue. Aegis keeps the queue and re-attempts delivery later (e.g. when
/// connectivity returns, or when it physically reaches a network). This is why
/// a distress signal "never gives up" even in a total blackout.
///
/// It is always available and never truly "fails" — it absorbs the packet for
/// later, which the resilience layer treats as a soft success / safety net.
class DtnChannel implements CommChannel {
  @override
  ChannelType get type => ChannelType.dtn;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<SendResult> send(SosPacket packet) async {
    try {
      // Store the full packet as JSON so it can be forwarded to the cloud
      // verbatim once connectivity returns.
      await SecretStore.instance.enqueueDtn(jsonEncode(packet.toMap()));
      final pending = (await SecretStore.instance.getDtnQueue()).length;
      return SendResult.queuedForLater(
          "Stored for forwarding — $pending packet(s) awaiting a route");
    } catch (e) {
      return SendResult.fail("DTN store failed: $e");
    }
  }
}
