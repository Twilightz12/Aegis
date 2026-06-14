import '../../models/channel_attempt.dart';
import '../../models/sos_packet.dart';

/// Result of a single channel delivery attempt.
class SendResult {
  final bool success;
  final String detail;

  /// When true the packet was accepted for *later* delivery (DTN) rather than
  /// delivered now — the resilience layer treats this as a soft success.
  final bool queued;

  const SendResult.ok(this.detail)
      : success = true,
        queued = false;
  const SendResult.fail(this.detail)
      : success = false,
        queued = false;
  const SendResult.queuedForLater(this.detail)
      : success = false,
        queued = true;
}

/// A pluggable transmission pathway. Every layer in the Communication
/// Resilience Layer — internet, SMS, mesh, LoRa, ultrasonic, satellite, DTN —
/// implements this same contract, which is what lets the orchestrator treat
/// them uniformly and fall through the chain.
abstract class CommChannel {
  ChannelType get type;

  /// Cheap pre-check: is this channel plausibly usable right now? Lets the
  /// layer skip obviously-dead channels quickly.
  Future<bool> isAvailable();

  /// Attempt to deliver the packet over this channel.
  Future<SendResult> send(SosPacket packet);
}
