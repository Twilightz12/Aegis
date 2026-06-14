import 'package:flutter/material.dart';

import '../models/channel_attempt.dart';
import '../models/sos_packet.dart';
import '../services/comm/demo_controls.dart';
import '../services/emergency_orchestrator.dart';
import '../services/voice_trigger_service.dart';
import 'aegis_setup_screen.dart';

/// The hidden Aegis command center — revealed only via the covert tap
/// sequence. Shows the live survivability workflow and the demo stage
/// controls. In a real deployment most of this is silent/background; it is
/// surfaced here so you can SEE the system working during a presentation.
class HiddenCommandCenter extends StatelessWidget {
  const HiddenCommandCenter({super.key});

  @override
  Widget build(BuildContext context) {
    final orch = EmergencyOrchestrator.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Aegis Command Center"),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "Covert setup",
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AegisSetupScreen())),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: orch,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _statusCard(context, orch),
              const SizedBox(height: 12),
              _controlButtons(context, orch),
              const SizedBox(height: 12),
              _voiceCard(),
              const SizedBox(height: 12),
              _threatCard(orch),
              const SizedBox(height: 12),
              _channelsCard(orch),
              const SizedBox(height: 12),
              _demoControlsCard(),
              const SizedBox(height: 12),
              _logCard(orch),
            ],
          );
        },
      ),
    );
  }

  Widget _statusCard(BuildContext context, EmergencyOrchestrator orch) {
    final active = orch.isActive;
    return Card(
      color: active ? Colors.red.shade900 : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(active ? Icons.shield : Icons.shield_outlined,
                size: 40, color: active ? Colors.white : Colors.grey),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(active ? "EMERGENCY ACTIVE" : "Standby",
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  if (orch.sessionId != null)
                    Text("Session: ${orch.sessionId}",
                        style: const TextStyle(fontSize: 12)),
                  if (orch.survivalMode)
                    const Text("⚡ Ultra Survival Mode engaged",
                        style: TextStyle(color: Colors.amber)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlButtons(BuildContext context, EmergencyOrchestrator orch) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.warning_amber),
            label: const Text("PANIC"),
            onPressed: () =>
                orch.activate(TriggerSource.panicButton),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text("Stand down"),
            onPressed: orch.isActive ? () => orch.deactivate() : null,
          ),
        ),
      ],
    );
  }

  Widget _voiceCard() {
    final v = VoiceTriggerService.instance;
    return AnimatedBuilder(
      animation: v,
      builder: (context, _) => Card(
        child: ListTile(
          leading: Icon(v.isListening ? Icons.mic : Icons.mic_off,
              color: v.isListening ? Colors.green : Colors.grey),
          title: Text(v.isListening
              ? "Listening for secret phrase…"
              : "Voice trigger ${v.isEnabled ? 'starting…' : 'off'}"),
          subtitle: Text(
            "Status: ${v.status}"
            "${v.lastHeard.isNotEmpty ? '\nHeard: "${v.lastHeard}"' : ''}",
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Switch(
            value: v.isEnabled,
            onChanged: (on) => on ? v.start() : v.stop(),
          ),
        ),
      ),
    );
  }

  Widget _threatCard(EmergencyOrchestrator orch) {
    final t = orch.threat;
    if (t == null) return const SizedBox.shrink();
    Color c;
    switch (t.level) {
      case "CRITICAL":
        c = Colors.red;
        break;
      case "HIGH":
        c = Colors.deepOrange;
        break;
      case "ELEVATED":
        c = Colors.amber;
        break;
      default:
        c = Colors.green;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text("Threat Assessment",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: c, borderRadius: BorderRadius.circular(12)),
                  child: Text("${t.level} ${(t.score * 100).round()}%",
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: t.score, color: c),
            const SizedBox(height: 8),
            ...t.reasons.map((r) => Text("• $r",
                style: const TextStyle(fontSize: 12))),
          ],
        ),
      ),
    );
  }

  Widget _channelsCard(EmergencyOrchestrator orch) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Communication Resilience Layer",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (orch.attempts.isEmpty)
              const Text("No transmission yet — trigger an emergency.",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ...orch.attempts.map(_channelRow),
          ],
        ),
      ),
    );
  }

  Widget _channelRow(ChannelAttempt a) {
    IconData icon;
    Color color;
    switch (a.status) {
      case AttemptStatus.success:
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case AttemptStatus.queued:
        icon = Icons.inventory_2;
        color = Colors.lightBlue;
        break;
      case AttemptStatus.trying:
        icon = Icons.sync;
        color = Colors.amber;
        break;
      case AttemptStatus.failed:
        icon = Icons.cancel;
        color = Colors.red;
        break;
      case AttemptStatus.skipped:
        icon = Icons.remove_circle_outline;
        color = Colors.grey;
        break;
      default:
        icon = Icons.radio_button_unchecked;
        color = Colors.grey;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(a.channel.label,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (!a.channel.isReal)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Text("SIM",
                            style: TextStyle(
                                fontSize: 9,
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                if (a.detail.isNotEmpty)
                  Text(a.detail,
                      style:
                          const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _demoControlsCard() {
    final d = DemoControls.instance;
    return AnimatedBuilder(
      animation: d,
      builder: (context, _) => Card(
        color: Colors.blueGrey.shade900,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("🎛  Demo Stage Controls",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const Text(
                  "Simulate infrastructure failure to show the cascade.",
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
              SwitchListTile(
                dense: true,
                title: const Text("Blackout Internet"),
                value: d.blackoutInternet,
                onChanged: d.setBlackoutInternet,
              ),
              SwitchListTile(
                dense: true,
                title: const Text("Blackout SMS"),
                value: d.blackoutSms,
                onChanged: d.setBlackoutSms,
              ),
              ...[
                ChannelType.mesh,
                ChannelType.lora,
                ChannelType.ultrasonic,
                ChannelType.satellite,
              ].map((t) => SwitchListTile(
                    dense: true,
                    title: Text("${t.label} in range (sim)"),
                    value: d.isInRange(t),
                    onChanged: (v) => d.setInRange(t, v),
                  )),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: d.simulateTotalBlackout,
                      child: const Text("Total blackout → satellite"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                      onPressed: d.reset, child: const Text("Reset")),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logCard(EmergencyOrchestrator orch) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Event Log",
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (orch.log.isEmpty)
              const Text("—",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ...orch.log.take(20).map((l) => Text(l,
                style: const TextStyle(
                    fontSize: 11, fontFamily: "monospace"))),
          ],
        ),
      ),
    );
  }
}
