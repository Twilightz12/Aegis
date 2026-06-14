import 'package:geolocator/geolocator.dart';
import '../models/sos_packet.dart';

/// Threat Assessment Engine.
///
/// Combines available signals into a single 0.0–1.0 confidence score so
/// responders can prioritise. This is a transparent, rule-based model (easy
/// to explain in a demo); it can later be swapped for an ML model behind the
/// same interface.
class ThreatAssessment {
  final double score; // 0.0 – 1.0
  final String level; // LOW / ELEVATED / HIGH / CRITICAL
  final List<String> reasons;

  ThreatAssessment(this.score, this.level, this.reasons);
}

class ThreatAssessmentService {
  ThreatAssessmentService._();
  static final ThreatAssessmentService instance = ThreatAssessmentService._();

  ThreatAssessment assess({
    required TriggerSource trigger,
    Position? position,
    int? batteryLevel,
    int panicTapCount = 0,
    bool repeatedTrigger = false,
  }) {
    double score = 0.0;
    final reasons = <String>[];

    // 1. Trigger type — a spoken duress phrase is a strong signal.
    switch (trigger) {
      case TriggerSource.voicePhrase:
        score += 0.45;
        reasons.add("Covert voice duress phrase detected");
        break;
      case TriggerSource.panicButton:
      case TriggerSource.wearable:
        score += 0.40;
        reasons.add("Manual / wearable panic activation");
        break;
      case TriggerSource.covertTaps:
        score += 0.30;
        reasons.add("Covert tap sequence activation");
        break;
      case TriggerSource.unknown:
        score += 0.20;
        break;
    }

    // 2. Abnormal movement — high speed can indicate forced transport.
    if (position != null && position.speed > 8) {
      // ~29 km/h+
      score += 0.20;
      reasons.add(
          "Rapid movement (${(position.speed * 3.6).toStringAsFixed(0)} km/h)");
    }

    // 3. Repeated / sustained triggering raises confidence.
    if (repeatedTrigger) {
      score += 0.15;
      reasons.add("Repeated distress signals");
    }

    // 4. Panic interaction intensity.
    if (panicTapCount >= 8) {
      score += 0.10;
      reasons.add("High-intensity panic interaction");
    }

    // 5. Critically low battery shortens the rescue window → escalate.
    if (batteryLevel != null && batteryLevel <= 10) {
      score += 0.10;
      reasons.add("Critically low battery — limited rescue window");
    }

    if (score > 1.0) score = 1.0;

    String level;
    if (score >= 0.8) {
      level = "CRITICAL";
    } else if (score >= 0.6) {
      level = "HIGH";
    } else if (score >= 0.4) {
      level = "ELEVATED";
    } else {
      level = "LOW";
    }

    return ThreatAssessment(score, level, reasons);
  }
}
