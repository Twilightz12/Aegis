/// How the emergency was triggered. Useful for the threat engine and for
/// responders to understand the situation.
enum TriggerSource { voicePhrase, covertTaps, panicButton, wearable, unknown }

/// A single self-contained emergency packet. This is the unit of information
/// that the Communication Resilience Layer relentlessly tries to deliver over
/// every available channel. It is intentionally compact so it survives
/// low-bandwidth links (SMS, LoRa, ultrasonic).
class SosPacket {
  final String sessionId;
  final String userId;
  final String userName;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final double? speed;
  final int? batteryLevel;
  final TriggerSource trigger;

  /// 0.0 – 1.0 confidence from the Threat Assessment Engine.
  final double threatScore;

  /// Human-readable threat level derived from [threatScore].
  final String threatLevel;

  /// Optional reference (e.g. cloud storage path) to preserved evidence.
  final String? evidenceRef;

  /// Monotonic sequence number for live-trail updates within a session.
  final int sequence;

  SosPacket({
    required this.sessionId,
    required this.userId,
    required this.userName,
    required this.timestamp,
    required this.trigger,
    required this.threatScore,
    required this.threatLevel,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.speed,
    this.batteryLevel,
    this.evidenceRef,
    this.sequence = 0,
  });

  Map<String, dynamic> toMap() => {
        "sessionId": sessionId,
        "userId": userId,
        "userName": userName,
        "timestamp": timestamp.toIso8601String(),
        "latitude": latitude,
        "longitude": longitude,
        "accuracy": accuracy,
        "speed": speed,
        "batteryLevel": batteryLevel,
        "trigger": trigger.name,
        "threatScore": threatScore,
        "threatLevel": threatLevel,
        "evidenceRef": evidenceRef,
        "sequence": sequence,
      };

  /// Ultra-compact single-line encoding for bandwidth-starved channels
  /// (SMS / LoRa / ultrasonic). Pipe-delimited, fixed order.
  String toCompactString() {
    final lat = latitude?.toStringAsFixed(5) ?? "?";
    final lng = longitude?.toStringAsFixed(5) ?? "?";
    return "AEGIS|$sessionId|$userName|$lat,$lng|"
        "bat${batteryLevel ?? '?'}|thr${(threatScore * 100).round()}|"
        "${trigger.name}|${timestamp.toIso8601String()}";
  }

  /// Short, human-readable SMS body for responders / contacts.
  String toSmsBody() {
    final loc = (latitude != null && longitude != null)
        ? "https://maps.google.com/?q=$latitude,$longitude"
        : "location unavailable";
    return "AEGIS EMERGENCY ($threatLevel)\n"
        "$userName needs help.\n"
        "Loc: $loc\n"
        "Battery: ${batteryLevel ?? '?'}%  Trigger: ${trigger.name}\n"
        "Session: $sessionId";
  }

  SosPacket copyWith({
    double? latitude,
    double? longitude,
    double? accuracy,
    double? speed,
    int? batteryLevel,
    String? evidenceRef,
    int? sequence,
    double? threatScore,
    String? threatLevel,
  }) {
    return SosPacket(
      sessionId: sessionId,
      userId: userId,
      userName: userName,
      timestamp: timestamp,
      trigger: trigger,
      threatScore: threatScore ?? this.threatScore,
      threatLevel: threatLevel ?? this.threatLevel,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      speed: speed ?? this.speed,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      evidenceRef: evidenceRef ?? this.evidenceRef,
      sequence: sequence ?? this.sequence,
    );
  }
}
