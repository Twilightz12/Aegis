import 'package:flutter/material.dart';
import '../theme/aegis_theme.dart';

/// A believable music-app settings screen. Purely decoy — it exposes nothing
/// about Aegis. The toggles work (held in local state) so it feels real.
class DecoySettingsScreen extends StatefulWidget {
  const DecoySettingsScreen({super.key});

  @override
  State<DecoySettingsScreen> createState() => _DecoySettingsScreenState();
}

class _DecoySettingsScreenState extends State<DecoySettingsScreen> {
  bool _dataSaver = false;
  bool _gapless = true;
  bool _normalize = true;
  bool _explicit = true;
  bool _autoplay = true;
  bool _notifs = true;
  String _quality = "High";
  String _crossfade = "6s";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        children: [
          _profileHeader(),
          _section("Playback"),
          _switch("Gapless playback", _gapless, (v) => setState(() => _gapless = v)),
          _switch("Autoplay similar songs", _autoplay,
              (v) => setState(() => _autoplay = v)),
          _switch("Normalize volume", _normalize,
              (v) => setState(() => _normalize = v)),
          _picker("Crossfade", _crossfade, ["Off", "3s", "6s", "12s"],
              (v) => setState(() => _crossfade = v)),
          _section("Audio Quality"),
          _picker("Streaming quality", _quality,
              ["Low", "Normal", "High", "Lossless"],
              (v) => setState(() => _quality = v)),
          _switch("Data saver", _dataSaver, (v) => setState(() => _dataSaver = v)),
          _section("Content"),
          _switch("Allow explicit content", _explicit,
              (v) => setState(() => _explicit = v)),
          _section("Notifications"),
          _switch("New releases & recommendations", _notifs,
              (v) => setState(() => _notifs = v)),
          _section("About"),
          _tile("Version", trailing: const Text("1.0.0",
              style: TextStyle(color: AegisColors.muted))),
          _tile("Terms & Privacy"),
          _tile("Help & Support"),
          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () {},
              child: const Text("Log out",
                  style: TextStyle(color: AegisColors.danger)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _profileHeader() => Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AegisColors.accentDim,
              child: const Icon(Icons.person, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text("Your Account",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text("Premium · Music",
                    style: TextStyle(color: AegisColors.muted, fontSize: 13)),
              ],
            ),
          ],
        ),
      );

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
        child: Text(t.toUpperCase(),
            style: const TextStyle(
                color: AegisColors.accent,
                fontSize: 12,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700)),
      );

  Widget _switch(String t, bool v, ValueChanged<bool> onChanged) => SwitchListTile(
        title: Text(t),
        value: v,
        onChanged: onChanged,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      );

  Widget _tile(String t, {Widget? trailing}) => ListTile(
        title: Text(t),
        trailing: trailing ??
            const Icon(Icons.chevron_right, color: AegisColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        onTap: () {},
      );

  Widget _picker(String t, String value, List<String> options,
          ValueChanged<String> onChanged) =>
      ListTile(
        title: Text(t),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: const TextStyle(color: AegisColors.muted)),
            const Icon(Icons.chevron_right, color: AegisColors.muted),
          ],
        ),
        onTap: () async {
          final picked = await showModalBottomSheet<String>(
            context: context,
            backgroundColor: AegisColors.surface,
            builder: (_) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: options
                    .map((o) => ListTile(
                          title: Text(o),
                          trailing: o == value
                              ? const Icon(Icons.check,
                                  color: AegisColors.accent)
                              : null,
                          onTap: () => Navigator.pop(context, o),
                        ))
                    .toList(),
              ),
            ),
          );
          if (picked != null) onChanged(picked);
        },
      );
}
