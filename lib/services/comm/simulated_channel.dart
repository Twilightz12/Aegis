import '../../models/channel_attempt.dart';
import '../../models/sos_packet.dart';
import 'comm_channel.dart';
import 'demo_controls.dart';

/// Stand-in for a radio transmission pathway (mesh / LoRa / ultrasonic /
/// satellite) that needs hardware we don't have on stage. It is CLEARLY a
/// simulation: availability is driven by the demo "in range" toggles, and a
/// successful send means "a peer/gateway acknowledged the compact packet".
///
/// The architecture around it is real — each one plugs into the same
/// [CommChannel] contract as the genuine internet/SMS layers, so swapping in
/// a true LoRa or BLE-mesh driver later requires no changes to the
/// orchestrator or resilience layer.
class SimulatedChannel implements CommChannel {
  @override
  final ChannelType type;

  /// Simulated round-trip latency so the UI visibly shows the layer "trying".
  final Duration latency;

  SimulatedChannel(this.type, {this.latency = const Duration(milliseconds: 700)});

  @override
  Future<bool> isAvailable() async {
    return DemoControls.instance.isInRange(type);
  }

  @override
  Future<SendResult> send(SosPacket packet) async {
    await Future.delayed(latency);
    if (!DemoControls.instance.isInRange(type)) {
      return SendResult.fail("No ${type.label} peer in range (simulated)");
    }
    // A real driver would frame packet.toCompactString() onto the radio here.
    final framed = packet.toCompactString();
    return SendResult.ok(
        "Acknowledged by ${type.label} peer (simulated, ${framed.length}B)");
  }
}
