import 'dart:io';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Captures ambient audio as preserved evidence the moment an emergency
/// session begins. Recording is silent — no shutter sound, no UI. The file
/// path is returned so the orchestrator can reference / upload it later.
class AudioEvidenceService {
  AudioEvidenceService._();
  static final AudioEvidenceService instance = AudioEvidenceService._();

  final AudioRecorder _recorder = AudioRecorder();
  String? _currentPath;
  bool _recording = false;

  bool get isRecording => _recording;
  String? get currentPath => _currentPath;

  Future<String?> startRecording(String sessionId) async {
    try {
      if (!await _recorder.hasPermission()) return null;
      final dir = await getApplicationDocumentsDirectory();
      final path = "${dir.path}/aegis_evidence_$sessionId.m4a";
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      _currentPath = path;
      _recording = true;
      return path;
    } catch (_) {
      _recording = false;
      return null;
    }
  }

  Future<String?> stopRecording() async {
    try {
      final path = await _recorder.stop();
      _recording = false;
      return path ?? _currentPath;
    } catch (_) {
      _recording = false;
      return _currentPath;
    }
  }

  /// Records a fixed-length evidence clip and returns its local file path.
  Future<String?> captureClip(String sessionId, Duration length) async {
    final path = await startRecording(sessionId);
    if (path == null) return null;
    await Future.delayed(length);
    return await stopRecording();
  }

  /// Uploads a local evidence file to Firebase Storage and returns its public
  /// download URL. Returns null on failure (offline / Storage not enabled),
  /// so the caller can queue it for forwarding when connectivity returns.
  Future<String?> uploadEvidence(String localPath, String sessionId) async {
    try {
      final file = File(localPath);
      if (!await file.exists()) return null;
      final name = localPath.split('/').last;
      final ref =
          FirebaseStorage.instance.ref('evidence/$sessionId/$name');
      await ref.putFile(file).timeout(const Duration(seconds: 30));
      return await ref.getDownloadURL().timeout(const Duration(seconds: 15));
    } catch (_) {
      return null;
    }
  }
}
