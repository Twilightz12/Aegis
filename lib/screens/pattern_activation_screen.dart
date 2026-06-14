import 'package:flutter/material.dart';

import '../models/sos_packet.dart';
import '../services/emergency_orchestrator.dart';
import '../services/secret_store.dart';
import '../theme/aegis_theme.dart';
import '../widgets/pattern_lock.dart';

/// Covert pattern activation surface.
///
/// Presented as an innocuous "library lock". Drawing the user's secret pattern
/// silently fires the emergency workflow and dismisses — with NO success
/// indication, identical to drawing a wrong pattern — so an onlooker cannot
/// tell whether anything happened.
class PatternActivationScreen extends StatefulWidget {
  const PatternActivationScreen({super.key});

  @override
  State<PatternActivationScreen> createState() =>
      _PatternActivationScreenState();
}

class _PatternActivationScreenState extends State<PatternActivationScreen> {
  Future<void> _onPattern(List<int> dots) async {
    final saved = await SecretStore.instance.getPattern();
    final matches = saved.isNotEmpty &&
        dots.length == saved.length &&
        List.generate(dots.length, (i) => dots[i] == saved[i])
            .every((e) => e);

    if (matches) {
      // Silent activation — no visible feedback whatsoever.
      await EmergencyOrchestrator.instance.activate(TriggerSource.covertTaps);
    }
    // Always dismiss the same way, whether correct or not.
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AegisColors.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: AegisColors.muted, size: 40),
            const SizedBox(height: 14),
            const Text("Library locked",
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text("Draw your pattern to continue",
                style: TextStyle(color: AegisColors.muted)),
            const SizedBox(height: 36),
            PatternLock(size: 300, onComplete: _onPattern),
          ],
        ),
      ),
    );
  }
}
