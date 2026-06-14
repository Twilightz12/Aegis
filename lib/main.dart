import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'services/dtn_forwarder.dart';
import 'theme/aegis_theme.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Firebase (Internet transmission layer). Guarded so the app
  // still runs if Firebase isn't reachable — the resilience layer will simply
  // report the internet channel as failed and fall through.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase init skipped/failed: $e");
  }

  // DTN store-and-forward: auto-flush queued packets + evidence when the
  // device regains connectivity.
  DtnForwarder.instance.init();

  runApp(const AegisApp());
}

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aegis',
      theme: AegisTheme.dark,
      home: const SplashScreen(),
    );
  }
}
