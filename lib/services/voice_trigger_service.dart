import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../models/sos_packet.dart';
import 'emergency_orchestrator.dart';
import 'secret_store.dart';

/// Covert voice activation.
///
/// Continuously records and transcribes speech on-device, and silently fires
/// the emergency workflow when it recognises the user's secret phrase — with
/// no visible indication. Matching is tolerant: it normalises punctuation/case
/// and accepts the phrase if it appears as a substring OR if ~70% of its words
/// are recognised in one utterance, so natural, slightly-misheard speech still
/// triggers.
class VoiceTriggerService extends ChangeNotifier {
  VoiceTriggerService._();
  static final VoiceTriggerService instance = VoiceTriggerService._();

  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _enabled = false;
  bool _paused = false; // temporarily yields the mic (e.g. to evidence recorder)
  bool _available = false;
  bool _listening = false;
  String _lastHeard = "";
  String _status = "idle";
  String? _localeId; // language the secret phrase is spoken in

  bool get isEnabled => _enabled;
  bool get isAvailable => _available;
  bool get isListening => _listening;
  String get lastHeard => _lastHeard;
  String get status => _status;

  Future<bool> _ensureInit() async {
    if (_available) return true;
    _available = await _speech.initialize(
      onStatus: _onStatus,
      onError: (e) {
        _status = "error: ${e.errorMsg}";
        notifyListeners();
        if (_enabled && !_paused) _scheduleRestart();
      },
    );
    notifyListeners();
    return _available;
  }

  /// Start always-on covert listening.
  Future<void> start() async {
    _enabled = true;
    _paused = false;
    _localeId = await SecretStore.instance.getVoiceLocale();
    if (!await _ensureInit()) {
      _status = "speech recognition unavailable on this device";
      notifyListeners();
      return;
    }
    await _listenOnce();
  }

  Future<void> stop() async {
    _enabled = false;
    _restartTimer?.cancel();
    try {
      await _speech.stop();
    } catch (_) {}
    _listening = false;
    _status = "stopped";
    notifyListeners();
  }

  /// Temporarily release the microphone (so the evidence recorder can use it),
  /// without forgetting that listening is enabled.
  Future<void> pauseListening() async {
    _paused = true;
    _restartTimer?.cancel();
    try {
      await _speech.stop();
    } catch (_) {}
    _listening = false;
    _status = "paused";
    notifyListeners();
  }

  /// Resume covert listening after [pauseListening].
  Future<void> resumeListening() async {
    if (!_enabled) return;
    _paused = false;
    await _listenOnce();
  }

  Future<void> _listenOnce() async {
    if (!_enabled || _paused || _speech.isListening) return;
    try {
      await _speech.listen(
        onResult: _onResult,
        localeId: _localeId,
        listenOptions: stt.SpeechListenOptions(
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 6),
          partialResults: true,
          cancelOnError: false,
          listenMode: stt.ListenMode.dictation,
        ),
      );
      _listening = true;
      _status = "listening";
      notifyListeners();
    } catch (_) {
      _scheduleRestart();
    }
  }

  void _onStatus(String s) {
    _status = s;
    if (s == "done" || s == "notListening") {
      _listening = false;
      if (_enabled && !_paused) _scheduleRestart();
    }
    notifyListeners();
  }

  Timer? _restartTimer;
  void _scheduleRestart() {
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(milliseconds: 500), () {
      if (_enabled && !_paused) _listenOnce();
    });
  }

  Future<void> _onResult(dynamic result) async {
    final heard = (result.recognizedWords as String?) ?? "";
    if (heard.trim().isEmpty) return;
    _lastHeard = heard;
    notifyListeners();

    final phrase = await SecretStore.instance.getSecretPhrase();
    if (phraseMatches(heard, phrase)) {
      _status = "PHRASE MATCHED — activating silently";
      notifyListeners();
      await EmergencyOrchestrator.instance.activate(TriggerSource.voicePhrase);
    }
  }

  // --- tolerant, Unicode-aware matching (works across Indian scripts) ---

  /// Lowercase, drop punctuation/symbols but KEEP letters/digits of any
  /// script (so Tamil/Telugu/etc. aren't wiped), collapse whitespace.
  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// True if [heard] reasonably contains [phrase] — exact substring, or ~70%
  /// of the phrase's words recognised. Shared by the live recognizer and the
  /// onboarding voice-verification step.
  static bool phraseMatches(String heard, String phrase) {
    final h = _normalize(heard);
    final p = _normalize(phrase);
    if (p.isEmpty) return false;
    if (h.contains(p)) return true;

    final phraseWords = p.split(' ').where((w) => w.isNotEmpty).toList();
    if (phraseWords.isEmpty) return false;
    final heardWords = h.split(' ').toSet();
    final matched = phraseWords.where(heardWords.contains).length;
    return matched / phraseWords.length >= 0.7;
  }

  @override
  void dispose() {
    _restartTimer?.cancel();
    super.dispose();
  }
}
