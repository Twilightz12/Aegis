import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import '../config/aegis_config.dart';
import '../models/channel_attempt.dart';
import '../models/sos_packet.dart';
import 'audio_evidence_service.dart';
import 'comm/comm_resilience_layer.dart';
import 'location_service.dart';
import 'secret_store.dart';
import 'survival_mode_service.dart';
import 'threat_assessment_service.dart';
import 'voice_trigger_service.dart';

/// Coordinates the entire survivability workflow once an emergency is
/// triggered — silently. Exposes live state (via [ChangeNotifier]) so the
/// hidden command center can render what's happening, but NONE of this surfaces
/// in the normal (decoy) UI.
class EmergencyOrchestrator extends ChangeNotifier {
  EmergencyOrchestrator._();
  static final EmergencyOrchestrator instance = EmergencyOrchestrator._();

  bool _active = false;
  bool get isActive => _active;

  String? sessionId;
  SosPacket? lastPacket;
  ThreatAssessment? threat;
  List<ChannelAttempt> attempts = [];
  bool survivalMode = false;
  int sequence = 0;
  final List<String> log = [];

  Timer? _trailTimer;

  void _addLog(String s) {
    final ts = DateTime.now().toIso8601String().substring(11, 19);
    log.insert(0, "[$ts] $s");
    if (log.length > 60) log.removeLast();
    notifyListeners();
  }

  /// Silently begins an emergency session. Safe to call from a voice trigger,
  /// tap sequence, or panic button. No-op if already active.
  Future<void> activate(TriggerSource trigger) async {
    if (_active) {
      _addLog("Re-trigger received (${trigger.name}) — escalating");
      await _pushUpdate(repeatedTrigger: true);
      return;
    }
    _active = true;
    sessionId = _newSessionId();
    sequence = 0;
    attempts = [];
    log.clear();
    _addLog("EMERGENCY ACTIVATED via ${trigger.name} — silent mode");
    notifyListeners();

    // 1. Preserve evidence — capture an audio clip, then upload it to cloud
    //    storage (or hold it for forwarding if offline). Runs in the background
    //    so it never delays getting the distress packet out.
    unawaited(_captureAndStoreEvidence(sessionId!));

    // 2. Survival mode decision.
    survivalMode =
        await SurvivalModeService.instance.shouldEngageSurvivalMode();
    final battery = await SurvivalModeService.instance.batteryLevel();
    if (survivalMode) _addLog("Ultra Survival Mode ENGAGED (battery $battery%)");

    // 3. First fix + threat assessment + first transmission. (Evidence is
    //    captured/uploaded asynchronously above; its URL is attached when ready.)
    await _pushUpdate(trigger: trigger, batteryOverride: battery);

    // 4. Begin live traceability loop.
    await _startTrail();
  }

  /// Captures a short audio clip as evidence and stores it in cloud storage.
  /// If upload fails (offline / Storage unavailable), the clip is queued so the
  /// DTN forwarder uploads it once connectivity returns — nothing is lost.
  Future<void> _captureAndStoreEvidence(String sid) async {
    // Yield the mic from the voice recognizer for the duration of the clip.
    await VoiceTriggerService.instance.pauseListening();
    final path = await AudioEvidenceService.instance
        .captureClip(sid, const Duration(seconds: 20));
    await VoiceTriggerService.instance.resumeListening();

    if (path == null) {
      _addLog("Evidence capture unavailable (mic permission?)");
      return;
    }
    _addLog("Evidence clip captured — uploading to cloud");

    final url = await AudioEvidenceService.instance.uploadEvidence(path, sid);
    if (url != null) {
      lastPacket = lastPacket?.copyWith(evidenceRef: url);
      try {
        await FirebaseFirestore.instance
            .collection(AegisConfig.sosCollection)
            .doc(sid)
            .set({"evidenceUrl": url}, SetOptions(merge: true))
            .timeout(const Duration(seconds: 12));
      } catch (_) {}
      _addLog("Evidence stored in cloud ✓");
    } else {
      await SecretStore.instance.enqueueEvidence(sid, path);
      _addLog("No route to upload — evidence held, will forward when online");
    }
    notifyListeners();
  }

  Future<void> _startTrail() async {
    _trailTimer?.cancel();
    final intervalSec =
        await SurvivalModeService.instance.locationIntervalSec();
    _addLog("Live traceability every ${intervalSec}s");
    _trailTimer =
        Timer.periodic(Duration(seconds: intervalSec), (_) => _pushUpdate());
  }

  TriggerSource _lastTrigger = TriggerSource.unknown;

  /// Builds a fresh packet from current sensors and runs it through the
  /// Communication Resilience Layer.
  Future<void> _pushUpdate({
    TriggerSource? trigger,
    String? evidenceRef,
    int? batteryOverride,
    bool repeatedTrigger = false,
  }) async {
    if (!_active || sessionId == null) return;
    _lastTrigger = trigger ?? _lastTrigger;

    final Position? pos =
        await LocationService.instance.getCurrentLocation();
    final battery =
        batteryOverride ?? await SurvivalModeService.instance.batteryLevel();

    threat = ThreatAssessmentService.instance.assess(
      trigger: _lastTrigger,
      position: pos,
      batteryLevel: battery,
      repeatedTrigger: repeatedTrigger,
    );

    final packet = SosPacket(
      sessionId: sessionId!,
      userId: await SecretStore.instance.getUserName(),
      userName: await SecretStore.instance.getUserName(),
      timestamp: DateTime.now(),
      trigger: _lastTrigger,
      threatScore: threat!.score,
      threatLevel: threat!.level,
      latitude: pos?.latitude,
      longitude: pos?.longitude,
      accuracy: pos?.accuracy,
      speed: pos?.speed,
      batteryLevel: battery,
      evidenceRef: evidenceRef ?? lastPacket?.evidenceRef,
      sequence: sequence++,
    );
    lastPacket = packet;
    _addLog(
        "Update #${packet.sequence} — threat ${threat!.level} (${(threat!.score * 100).round()}%)");

    attempts = await CommResilienceLayer.instance.deliver(
      packet,
      onUpdate: (a) {
        attempts = a;
        notifyListeners();
      },
    );

    final ok = attempts.any((a) => a.status == AttemptStatus.success);
    final queued = attempts.any((a) => a.status == AttemptStatus.queued);
    _addLog(ok
        ? "Delivered via ${attempts.firstWhere((a) => a.status == AttemptStatus.success).channel.label}"
        : queued
            ? "No live route — packet stored (DTN) for forwarding"
            : "Delivery failed on all channels");
    notifyListeners();
  }

  /// Silently stands down the emergency session.
  Future<void> deactivate() async {
    if (!_active) return;
    _trailTimer?.cancel();
    _trailTimer = null;
    await AudioEvidenceService.instance.stopRecording();
    // Resume covert listening now the mic is free again.
    await VoiceTriggerService.instance.resumeListening();
    _addLog("Session stood down");
    _active = false;
    notifyListeners();
  }

  String _newSessionId() {
    final now = DateTime.now();
    return "AEG-${now.millisecondsSinceEpoch.toRadixString(36).toUpperCase()}";
  }
}
