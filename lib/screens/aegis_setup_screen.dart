import 'package:flutter/material.dart';

import '../services/secret_store.dart';
import '../services/voice_trigger_service.dart';

/// Covert setup — reachable only from inside the hidden command center.
/// Lets the user personalise their secret phrase, emergency contacts, and
/// display name. Saved locally so the system can run silently afterwards.
class AegisSetupScreen extends StatefulWidget {
  const AegisSetupScreen({super.key});

  @override
  State<AegisSetupScreen> createState() => _AegisSetupScreenState();
}

class _AegisSetupScreenState extends State<AegisSetupScreen> {
  final _phrase = TextEditingController();
  final _contacts = TextEditingController();
  final _name = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _phrase.text = await SecretStore.instance.getSecretPhrase();
    _contacts.text = (await SecretStore.instance.getContacts()).join(", ");
    _name.text = await SecretStore.instance.getUserName();
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    await SecretStore.instance.setSecretPhrase(_phrase.text);
    await SecretStore.instance.setContacts(
        _contacts.text.split(",").map((e) => e.trim()).toList());
    await SecretStore.instance.setUserName(_name.text.trim());

    // Restart the voice listener so the new phrase takes effect immediately.
    await VoiceTriggerService.instance.stop();
    await VoiceTriggerService.instance.start();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Saved. Listening for new phrase.")));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Covert Setup")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                      labelText: "Your name (sent to responders)"),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phrase,
                  decoration: const InputDecoration(
                    labelText: "Secret activation phrase",
                    helperText:
                        "Spoken aloud, this silently triggers Aegis. Keep it natural.",
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _contacts,
                  decoration: const InputDecoration(
                    labelText: "Emergency contacts (comma separated)",
                    helperText: "E.164 format, e.g. +9198XXXXXXXX",
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                    onPressed: _save, child: const Text("Save settings")),
              ],
            ),
    );
  }
}
