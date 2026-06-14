import 'dart:async';
import 'package:flutter/material.dart';

import '../services/secret_store.dart';
import '../theme/aegis_theme.dart';
import '../widgets/aegis_logo.dart';
import 'music_home_screen.dart';
import 'onboarding/onboarding_screen.dart';

/// Elegant branded splash. Routes first-time users into onboarding, and
/// returning users straight to the decoy home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    final onboarded = await SecretStore.instance.isOnboarded();
    await Future.delayed(const Duration(milliseconds: 1900));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            onboarded ? const MusicHomeScreen() : const OnboardingScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AegisColors.bg,
      body: Stack(
        children: [
          const Center(child: AegisHero(size: 300)),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AegisColors.accentDim),
                  ),
                  SizedBox(height: 16),
                  Text("SECURING SESSION",
                      style: TextStyle(
                          color: AegisColors.muted,
                          fontSize: 10,
                          letterSpacing: 3)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
