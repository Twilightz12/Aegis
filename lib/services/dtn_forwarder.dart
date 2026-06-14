import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../config/aegis_config.dart';
import 'audio_evidence_service.dart';
import 'secret_store.dart';

/// Delay-Tolerant Networking forwarder.
///
/// Watches connectivity and, the moment the device is back online, flushes:
///  1. queued SOS packets (stored by [DtnChannel] when every channel failed)
///     → written to Firestore, so a distress signal recorded in a dead zone
///     still reaches responders later.
///  2. queued audio evidence files → uploaded to Firebase Storage, with the
///     download URL attached to the session.
///
/// This is what makes "store-and-forward" real: nothing captured offline is
/// lost; it is delivered automatically when a route appears.
class DtnForwarder {
  DtnForwarder._();
  static final DtnForwarder instance = DtnForwarder._();

  StreamSubscription? _sub;
  bool _flushing = false;

  void init() {
    _sub ??= Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) flush();
    });
    // Also attempt a flush at startup, in case items were queued last run.
    flush();
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
  }

  /// Returns how many items were forwarded.
  Future<int> flush() async {
    if (_flushing) return 0;
    _flushing = true;
    int forwarded = 0;
    try {
      forwarded += await _flushPackets();
      forwarded += await _flushEvidence();
    } finally {
      _flushing = false;
    }
    return forwarded;
  }

  Future<int> _flushPackets() async {
    final queue = await SecretStore.instance.getDtnQueue();
    if (queue.isEmpty) return 0;

    final db = FirebaseFirestore.instance;
    final remaining = <String>[];
    int sent = 0;

    for (final entry in queue) {
      try {
        final map = jsonDecode(entry) as Map<String, dynamic>;
        final sid = map['sessionId'] as String? ?? 'unknown';
        await db
            .collection(AegisConfig.sosCollection)
            .doc(sid)
            .set({
              ...map,
              "forwardedFromDtn": true,
              "lastUpdate": FieldValue.serverTimestamp(),
              "status": "active",
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 12));
        // Also append to the trail for traceability.
        await db
            .collection(AegisConfig.sosCollection)
            .doc(sid)
            .collection(AegisConfig.trailSubcollection)
            .add({...map, "serverTime": FieldValue.serverTimestamp()})
            .timeout(const Duration(seconds: 12));
        sent++;
      } catch (_) {
        remaining.add(entry); // keep for the next attempt
      }
    }

    if (remaining.isEmpty) {
      await SecretStore.instance.clearDtnQueue();
    } else {
      await SecretStore.instance.setDtnQueue(remaining);
    }
    return sent;
  }

  Future<int> _flushEvidence() async {
    final queue = await SecretStore.instance.getEvidenceQueue();
    if (queue.isEmpty) return 0;

    final db = FirebaseFirestore.instance;
    final remaining = <String>[];
    int sent = 0;

    for (final entry in queue) {
      final i = entry.indexOf('|');
      if (i < 0) continue;
      final sid = entry.substring(0, i);
      final path = entry.substring(i + 1);
      final url =
          await AudioEvidenceService.instance.uploadEvidence(path, sid);
      if (url != null) {
        try {
          await db
              .collection(AegisConfig.sosCollection)
              .doc(sid)
              .set({"evidenceUrl": url}, SetOptions(merge: true))
              .timeout(const Duration(seconds: 12));
        } catch (_) {}
        sent++;
      } else {
        remaining.add(entry);
      }
    }

    await SecretStore.instance.setEvidenceQueue(remaining);
    return sent;
  }
}
