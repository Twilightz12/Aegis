import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../config/aegis_config.dart';
import '../../models/channel_attempt.dart';
import '../../models/sos_packet.dart';
import 'comm_channel.dart';

/// REAL channel. Writes the emergency packet to Firebase Firestore over the
/// internet. The session document holds the latest snapshot; each live update
/// is also appended to a `trail` subcollection for full traceability. A web
/// dashboard (or the Firebase console) shows this updating live during a demo.
class InternetChannel implements CommChannel {
  @override
  ChannelType get type => ChannelType.internet;

  @override
  Future<bool> isAvailable() async {
    try {
      final result = await Connectivity().checkConnectivity();
      // connectivity_plus 5.x returns a single ConnectivityResult.
      // Only treat a definite "none" as unavailable; for anything else let the
      // actual write be the source of truth (avoids false negatives on
      // captive/VPN/unknown states).
      return result != ConnectivityResult.none;
    } catch (_) {
      // If connectivity can't be determined, optimistically try the write.
      return true;
    }
  }

  @override
  Future<SendResult> send(SosPacket packet) async {
    try {
      final db = FirebaseFirestore.instance;
      final sessionRef =
          db.collection(AegisConfig.sosCollection).doc(packet.sessionId);

      // Upsert the session summary (latest known state).
      await sessionRef.set(
        {
          ...packet.toMap(),
          "lastUpdate": FieldValue.serverTimestamp(),
          "status": "active",
        },
        SetOptions(merge: true),
      ).timeout(const Duration(seconds: 12));

      // Append this point to the live trail.
      await sessionRef
          .collection(AegisConfig.trailSubcollection)
          .add({
            ...packet.toMap(),
            "serverTime": FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 12));

      return const SendResult.ok("Delivered to Firebase (live)");
    } catch (e) {
      return SendResult.fail("Firebase send failed: $e");
    }
  }
}
