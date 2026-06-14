import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../config/aegis_config.dart';
import '../../config/country_emergency.dart';
import '../../config/voice_languages.dart';
import '../../services/secret_store.dart';
import '../../services/voice_trigger_service.dart';
import '../../theme/aegis_theme.dart';
import '../../widgets/aegis_logo.dart';
import '../../widgets/pattern_lock.dart';
import '../music_home_screen.dart';

/// First-run account setup. Walks the user through Terms, profile, covert
/// configuration (secret phrase, trigger song + tap count) and mesh consent,
/// then hands off to the decoy home screen.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pager = PageController();
  int _step = 0;

  // form state
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phrase = TextEditingController(text: AegisConfig.defaultSecretPhrase);
  final _contacts = TextEditingController();
  bool _terms = false;
  bool _mesh = false;
  int _songIndex = 0;
  int _taps = AegisConfig.tapsToReveal;
  Country _country = kCountries.first;
  bool _useEmergencyLine = false;
  final _emergencyNum =
      TextEditingController(text: kCountries.first.emergency);
  List<int> _pattern = [];

  // voice language + verification (the "authentication" of the phrase)
  String _localeCode = kVoiceLanguages.first.code;
  final stt.SpeechToText _verifySpeech = stt.SpeechToText();
  bool _phraseVerified = false;
  bool _verifying = false;
  bool _verifyUnavailable = false;
  String _verifyHeard = "";

  static const _lastStep = 8;

  bool get _canContinue {
    switch (_step) {
      case 1:
        return _terms;
      case 2:
        return _name.text.trim().isNotEmpty;
      case 3:
        // Phrase set AND voice-verified (or verification unavailable on device).
        return _phrase.text.trim().isNotEmpty &&
            (_phraseVerified || _verifyUnavailable);
      case 4:
        return _contacts.text.trim().isNotEmpty;
      default:
        return true;
    }
  }

  void _next() {
    if (!_canContinue) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please complete this step to continue")));
      return;
    }
    if (_step == _lastStep) {
      _finish();
      return;
    }
    setState(() => _step++);
    _pager.animateToPage(_step,
        duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step--);
    _pager.animateToPage(_step,
        duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  Future<void> _finish() async {
    final s = SecretStore.instance;
    await s.setUserName(_name.text.trim());
    await s.setUserEmail(_email.text.trim());
    await s.setSecretPhrase(_phrase.text.trim());
    await s.setVoiceLocale(_localeCode);
    await s.setContacts(
        _contacts.text.split(",").map((e) => e.trim()).toList());
    await s.setTriggerSongIndex(_songIndex);
    await s.setTapsToReveal(_taps);
    await s.setCountry(_country.code);
    await s.setUseEmergencyLine(_useEmergencyLine);
    await s.setEmergencyNumber(_emergencyNum.text);
    await s.setPattern(_pattern);
    await s.setTermsAccepted(true);
    await s.setMeshConsent(_mesh);
    await s.setOnboarded(true);

    // Request the system permissions Aegis needs to operate silently.
    await [
      Permission.microphone,
      Permission.speech,
      Permission.location,
      Permission.locationWhenInUse,
      Permission.sms,
      if (_mesh) Permission.bluetoothScan,
      if (_mesh) Permission.bluetoothConnect,
      if (_mesh) Permission.nearbyWifiDevices,
    ].request();

    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => const MusicHomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _progressBar(),
            Expanded(
              child: PageView(
                controller: _pager,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _welcome(),
                  _termsStep(),
                  _profileStep(),
                  _phraseStep(),
                  _contactsStep(),
                  _covertStep(),
                  _patternStep(),
                  _meshStep(),
                  _finishStep(),
                ],
              ),
            ),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  // ---- chrome ----

  Widget _progressBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: List.generate(_lastStep + 1, (i) {
          final active = i <= _step;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: active ? AegisColors.accent : AegisColors.stroke,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _bottomBar() {
    final isFinish = _step == _lastStep;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Row(
        children: [
          if (_step > 0)
            OutlinedButton(
                onPressed: _back, child: const Text("Back"))
          else
            const SizedBox(width: 4),
          const Spacer(),
          ElevatedButton(
            onPressed: _next,
            child: Text(isFinish
                ? "Enter Aegis"
                : _step == 0
                    ? "Get Started"
                    : "Continue"),
          ),
        ],
      ),
    );
  }

  Widget _stepScaffold(
      {required String title, String? subtitle, required Widget child}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle,
                style: const TextStyle(color: AegisColors.muted, height: 1.4)),
          ],
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }

  // ---- steps ----

  Widget _welcome() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: AegisHero(size: 300),
      ),
    );
  }

  Widget _termsStep() {
    return _stepScaffold(
      title: "Terms & Conditions",
      subtitle: "Please read and accept to continue.",
      child: Column(
        children: [
          Container(
            height: 280,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AegisColors.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AegisColors.stroke),
            ),
            child: const SingleChildScrollView(
              child: Text(
                "AEGIS — TERMS OF USE & CONSENT\n\n"
                "1. Purpose. Aegis is a personal safety tool that can silently "
                "capture and transmit distress information on your behalf.\n\n"
                "2. Covert operation. Aegis runs behind a decoy interface. You "
                "configure a secret phrase and a hidden tap sequence to activate "
                "or reveal it.\n\n"
                "3. Data. When activated, Aegis may collect your location, "
                "device telemetry, ambient audio and timestamps as evidence, and "
                "transmit them to your chosen emergency contacts and secure cloud "
                "services.\n\n"
                "4. Communication. Aegis attempts delivery over multiple "
                "channels (internet, SMS, and — where available — peer-to-peer "
                "mesh, long-range radio, and satellite).\n\n"
                "5. No guarantee. Aegis maximises the probability of reaching "
                "help but cannot guarantee delivery or rescue. It does not "
                "replace emergency services.\n\n"
                "6. Consent. By continuing you consent to the collection and "
                "transmission of the above data during an emergency session.\n\n"
                "7. Responsible use. Do not use Aegis to send false alarms.\n",
                style: TextStyle(color: AegisColors.muted, height: 1.5, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _checkTile(
            value: _terms,
            onChanged: (v) => setState(() => _terms = v),
            label: "I have read and agree to the Terms & Conditions",
          ),
        ],
      ),
    );
  }

  Widget _profileStep() {
    return _stepScaffold(
      title: "Your Profile",
      subtitle: "This is what responders see when Aegis sends for help.",
      child: Column(
        children: [
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: "Full name"),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
                labelText: "Email (optional)"),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyVoice() async {
    if (_phrase.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Type your phrase first")));
      return;
    }
    // Ensure mic access before the recognizer initializes (it's normally
    // requested at the end of onboarding).
    await [Permission.microphone, Permission.speech].request();
    final ok = await _verifySpeech.initialize();
    if (!ok) {
      setState(() => _verifyUnavailable = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              "Speech recognition unavailable on this device — you can continue.")));
      return;
    }
    setState(() {
      _verifying = true;
      _verifyHeard = "";
      _phraseVerified = false;
    });
    await _verifySpeech.listen(
      localeId: _localeCode,
      onResult: (r) {
        setState(() => _verifyHeard = r.recognizedWords);
        if (r.finalResult) {
          final match = VoiceTriggerService.phraseMatches(
              r.recognizedWords, _phrase.text);
          setState(() {
            _verifying = false;
            _phraseVerified = match;
          });
        }
      },
      listenOptions: stt.SpeechListenOptions(
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
      ),
    );
    // Safety: if no final result fires, stop after the window.
    Future.delayed(const Duration(seconds: 9), () async {
      if (mounted && _verifying) {
        await _verifySpeech.stop();
        final match =
            VoiceTriggerService.phraseMatches(_verifyHeard, _phrase.text);
        setState(() {
          _verifying = false;
          _phraseVerified = match;
        });
      }
    });
  }

  Widget _phraseStep() {
    final lang = voiceLangByCode(_localeCode);
    return _stepScaffold(
      title: "Secret Activation Phrase",
      subtitle:
          "Spoken aloud, this silently triggers an emergency. Pick a language, "
          "set your phrase, then say it once so Aegis can authenticate it.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Language", style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AegisColors.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AegisColors.stroke),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _localeCode,
                isExpanded: true,
                dropdownColor: AegisColors.surfaceHigh,
                items: kVoiceLanguages
                    .map((l) => DropdownMenuItem(
                          value: l.code,
                          child: Text("${l.name}  ·  ${l.nativeName}",
                              style: const TextStyle(fontSize: 14)),
                        ))
                    .toList(),
                onChanged: (c) => setState(() {
                  _localeCode = c ?? _localeCode;
                  _phraseVerified = false; // re-verify on language change
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phrase,
            onChanged: (_) => setState(() => _phraseVerified = false),
            decoration: InputDecoration(
              labelText: "Secret phrase (in ${lang.name})",
              helperText: "Type it in ${lang.nativeName} script or transliteration",
            ),
          ),
          const SizedBox(height: 20),
          // Voice authentication
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _phraseVerified
                  ? AegisColors.accent.withValues(alpha: 0.10)
                  : AegisColors.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: _phraseVerified
                      ? AegisColors.accent
                      : AegisColors.stroke),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      _phraseVerified
                          ? Icons.verified
                          : Icons.record_voice_over,
                      color: _phraseVerified
                          ? AegisColors.accent
                          : AegisColors.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _phraseVerified
                            ? "Voice authenticated ✓"
                            : _verifying
                                ? "Listening… say your phrase"
                                : "Authenticate by speaking your phrase",
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                if (_verifyHeard.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Heard: \"$_verifyHeard\"",
                        style: const TextStyle(
                            color: AegisColors.muted, fontSize: 12)),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _verifying ? null : _verifyVoice,
                    icon: Icon(_verifying ? Icons.mic : Icons.mic_none),
                    label: Text(_verifying
                        ? "Listening…"
                        : _phraseVerified
                            ? "Re-record"
                            : "Speak to authenticate"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactsStep() {
    return _stepScaffold(
      title: "Emergency Contacts",
      subtitle:
          "Aegis contacts your country's emergency number FIRST, then these "
          "people. Add as many as you like, separated by commas.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _checkTile(
            value: _useEmergencyLine,
            onChanged: (v) => setState(() => _useEmergencyLine = v),
            label: "Also alert emergency services / a helpline",
          ),
          if (_useEmergencyLine) ...[
            const SizedBox(height: 16),
            const Text("Country (sets the default number)",
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AegisColors.surfaceHigh,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AegisColors.stroke),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Country>(
                  value: _country,
                  isExpanded: true,
                  dropdownColor: AegisColors.surfaceHigh,
                  items: kCountries
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                                "${c.name}  ·  emergency ${c.emergency}",
                                style: const TextStyle(fontSize: 14)),
                          ))
                      .toList(),
                  onChanged: (c) => setState(() {
                    _country = c ?? _country;
                    _emergencyNum.text = _country.emergency;
                  }),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emergencyNum,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: "Emergency services number",
                helperText:
                    "Defaults to the public emergency line. For testing, use a "
                    "number you control — never a live 112/911.",
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AegisColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AegisColors.danger.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.warning_amber,
                      color: AegisColors.danger, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "This number is alerted first on every SOS. Use a test "
                      "number for the demo to avoid contacting real services.",
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text("Personal contacts",
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _contacts,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.phone,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: "Contacts (comma separated)",
              helperText: "e.g. +9198XXXXXXXX, +9197XXXXXXXX",
            ),
          ),
        ],
      ),
    );
  }

  Widget _covertStep() {
    return _stepScaffold(
      title: "Covert Access",
      subtitle:
          "Pick the song that secretly opens Aegis, and how many taps it takes. "
          "Only you will know.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Trigger song",
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          ...List.generate(kDecoySongs.length, (i) {
            final song = kDecoySongs[i];
            final selected = i == _songIndex;
            return GestureDetector(
              onTap: () => setState(() => _songIndex = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected
                      ? AegisColors.accent.withValues(alpha: 0.12)
                      : AegisColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? AegisColors.accent : AegisColors.stroke,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.music_note,
                        size: 18,
                        color: selected
                            ? AegisColors.accent
                            : AegisColors.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(song.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          Text(song.artist,
                              style: const TextStyle(
                                  color: AegisColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle,
                          color: AegisColors.accent, size: 20),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text("Taps to reveal",
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                    color: AegisColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20)),
                child: Text("$_taps taps",
                    style: const TextStyle(
                        color: AegisColors.accent,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          Slider(
            value: _taps.toDouble(),
            min: 3,
            max: 10,
            divisions: 7,
            activeColor: AegisColors.accent,
            label: "$_taps",
            onChanged: (v) => setState(() => _taps = v.round()),
          ),
        ],
      ),
    );
  }

  Widget _patternStep() {
    return _stepScaffold(
      title: "Secret Pattern (optional)",
      subtitle:
          "Draw a pattern that silently activates an emergency — no screen "
          "change, no sound, no sign it fired. Connect at least 4 dots.",
      child: Column(
        children: [
          Center(
            child: PatternLock(
              size: 280,
              onComplete: (dots) {
                if (dots.length >= 4) {
                  setState(() => _pattern = dots);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text("Pattern saved"),
                      duration: Duration(milliseconds: 900)));
                } else if (dots.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text("Use at least 4 dots"),
                      duration: Duration(milliseconds: 900)));
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                  _pattern.isEmpty
                      ? Icons.gesture
                      : Icons.check_circle,
                  size: 18,
                  color: _pattern.isEmpty
                      ? AegisColors.muted
                      : AegisColors.accent),
              const SizedBox(width: 8),
              Text(
                _pattern.isEmpty
                    ? "No pattern set — draw one above"
                    : "Pattern set (${_pattern.length} points)",
                style: const TextStyle(color: AegisColors.muted),
              ),
              if (_pattern.isNotEmpty) ...[
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => setState(() => _pattern = []),
                  child: const Text("Clear",
                      style: TextStyle(color: AegisColors.danger)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          const Text("You can skip this and set it later in covert setup.",
              style: TextStyle(color: AegisColors.muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _meshStep() {
    return _stepScaffold(
      title: "Peer-to-Peer Mesh",
      subtitle:
          "When networks fail, Aegis can relay your distress signal device-to-"
          "device through a nearby mesh of phones until it reaches coverage.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AegisColors.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AegisColors.stroke),
            ),
            child: Column(
              children: const [
                _MeshPoint(icon: Icons.hub, text: "Relays your SOS through nearby Aegis devices"),
                SizedBox(height: 12),
                _MeshPoint(icon: Icons.wifi_tethering, text: "Uses Bluetooth & Wi-Fi to reach beyond dead zones"),
                SizedBox(height: 12),
                _MeshPoint(icon: Icons.lock, text: "Packets are compact and encrypted"),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _checkTile(
            value: _mesh,
            onChanged: (v) => setState(() => _mesh = v),
            label: "Allow Aegis to use peer-to-peer mesh networking",
          ),
          const SizedBox(height: 6),
          const Text(
            "You can change this later. Declining keeps internet & SMS routing.",
            style: TextStyle(color: AegisColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _finishStep() {
    return _stepScaffold(
      title: "You're protected",
      subtitle: "Aegis will now run quietly in the background.",
      child: Column(
        children: [
          const SizedBox(height: 8),
          const Center(child: AegisLogo(size: 84)),
          const SizedBox(height: 24),
          _summaryRow("Secret phrase", "\"${_phrase.text.trim()}\""),
          _summaryRow("Trigger song",
              "${kDecoySongs[_songIndex].title} · $_taps taps"),
          _summaryRow("Secret pattern",
              _pattern.isEmpty ? "Not set" : "${_pattern.length} points"),
          _summaryRow(
              "Emergency line",
              _useEmergencyLine
                  ? "${_country.emergency} (${_country.name}) — contacted first"
                  : "Off — personal contacts only"),
          _summaryRow("Personal contacts",
              _contacts.text.trim().isEmpty ? "—" : _contacts.text.trim()),
          _summaryRow("Mesh networking", _mesh ? "Enabled" : "Off"),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AegisColors.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AegisColors.accent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: const [
                Icon(Icons.shield, color: AegisColors.accent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Tap your trigger song the chosen number of times to reach "
                    "the hidden command center.",
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 130,
                child: Text(k,
                    style: const TextStyle(color: AegisColors.muted))),
            Expanded(
                child: Text(v,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );

  Widget _checkTile(
      {required bool value,
      required ValueChanged<bool> onChanged,
      required String label}) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: value
              ? AegisColors.accent.withValues(alpha: 0.10)
              : AegisColors.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: value ? AegisColors.accent : AegisColors.stroke),
        ),
        child: Row(
          children: [
            Icon(value ? Icons.check_box : Icons.check_box_outline_blank,
                color: value ? AegisColors.accent : AegisColors.muted),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: const TextStyle(height: 1.3))),
          ],
        ),
      ),
    );
  }
}

class _MeshPoint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MeshPoint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AegisColors.accent, size: 20),
        const SizedBox(width: 14),
        Expanded(child: Text(text, style: const TextStyle(height: 1.3))),
      ],
    );
  }
}
