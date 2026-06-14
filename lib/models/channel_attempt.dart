/// The transmission channels Aegis can route an emergency packet through,
/// in default priority order. The Communication Resilience Layer walks this
/// list until one succeeds (and keeps trying lower-priority ones for
/// redundancy when configured to).
enum ChannelType {
  internet, // Firebase / HTTPS  — real
  sms, // Cellular SMS       — real
  mesh, // BLE/Wi-Fi mesh    — simulated in this demo
  lora, // LoRa long-range   — simulated in this demo
  ultrasonic, // Audio device-to-device — simulated in this demo
  satellite, // Sat messaging     — simulated in this demo
  dtn, // Delay-tolerant store-and-forward — real (local queue)
}

extension ChannelTypeLabel on ChannelType {
  String get label {
    switch (this) {
      case ChannelType.internet:
        return "Internet (Firebase)";
      case ChannelType.sms:
        return "SMS Fallback";
      case ChannelType.mesh:
        return "Mesh Network";
      case ChannelType.lora:
        return "LoRa Long-Range";
      case ChannelType.ultrasonic:
        return "Ultrasonic Relay";
      case ChannelType.satellite:
        return "Satellite";
      case ChannelType.dtn:
        return "Delay-Tolerant (store & forward)";
    }
  }

  /// Whether this channel is a real working implementation in the demo
  /// (vs a clearly-labeled simulation that stands in for radio hardware).
  bool get isReal {
    switch (this) {
      case ChannelType.internet:
      case ChannelType.sms:
      case ChannelType.dtn:
        return true;
      case ChannelType.mesh:
      case ChannelType.lora:
      case ChannelType.ultrasonic:
      case ChannelType.satellite:
        return false;
    }
  }
}

enum AttemptStatus { pending, trying, success, failed, skipped, queued }

/// The outcome of trying to deliver a packet over one channel. The hidden
/// command center renders a live list of these so the operator can see the
/// resilience layer working in real time.
class ChannelAttempt {
  final ChannelType channel;
  AttemptStatus status;
  String detail;
  DateTime updatedAt;

  ChannelAttempt({
    required this.channel,
    this.status = AttemptStatus.pending,
    this.detail = "",
    required this.updatedAt,
  });
}
