import 'package:shared_preferences/shared_preferences.dart';
import '../config/aegis_config.dart';
import '../config/country_emergency.dart';

/// Persists user-configured covert settings (secret phrase, contacts, name)
/// and the Delay-Tolerant Networking queue. Everything here is local so the
/// app can be set up once and then operate silently.
class SecretStore {
  SecretStore._();
  static final SecretStore instance = SecretStore._();

  static const _kPhrase = "aegis_secret_phrase";
  static const _kContacts = "aegis_contacts";
  static const _kName = "aegis_user_name";
  static const _kDtnQueue = "aegis_dtn_queue";
  static const _kOnboarded = "aegis_onboarded";
  static const _kTerms = "aegis_terms_accepted";
  static const _kMesh = "aegis_mesh_consent";
  static const _kTriggerSong = "aegis_trigger_song_index";
  static const _kTaps = "aegis_taps_to_reveal";
  static const _kEmail = "aegis_user_email";
  static const _kCountry = "aegis_country_code";
  static const _kPattern = "aegis_unlock_pattern";
  static const _kUseEmergencyLine = "aegis_use_emergency_line";
  static const _kEmergencyNumber = "aegis_emergency_number";
  static const _kLocale = "aegis_voice_locale";

  SharedPreferences? _prefs;
  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<String> getSecretPhrase() async =>
      (await _p).getString(_kPhrase) ?? AegisConfig.defaultSecretPhrase;

  Future<void> setSecretPhrase(String v) async =>
      (await _p).setString(_kPhrase, v.trim().toLowerCase());

  /// The user's personal emergency contacts (as entered).
  Future<List<String>> getContacts() async {
    final list = (await _p).getStringList(_kContacts);
    return (list == null || list.isEmpty)
        ? AegisConfig.defaultEmergencyContacts
        : list;
  }

  Future<void> setContacts(List<String> contacts) async => (await _p)
      .setStringList(_kContacts, contacts.where((c) => c.trim().isNotEmpty).toList());

  /// The full recipient list Aegis actually contacts. If the user opted in,
  /// the country public emergency number is placed FIRST, followed by personal
  /// contacts (de-duped). If they opted out, only personal contacts are used.
  Future<List<String>> getResolvedContacts() async {
    final personal = await getContacts();
    final ordered = <String>[];
    if (await useEmergencyLine()) {
      ordered.add(await getEmergencyNumber());
    }
    for (final c in personal) {
      final t = c.trim();
      if (t.isNotEmpty && !ordered.contains(t)) ordered.add(t);
    }
    return ordered;
  }

  /// Whether to also alert the country's public emergency number first.
  Future<bool> useEmergencyLine() async =>
      (await _p).getBool(_kUseEmergencyLine) ?? true;

  Future<void> setUseEmergencyLine(bool v) async =>
      (await _p).setBool(_kUseEmergencyLine, v);

  /// The number used for emergency services. Defaults to the country's public
  /// emergency number, but the user can override it (e.g. a demo test number,
  /// or a specific helpline that accepts alerts).
  Future<String> getEmergencyNumber() async {
    final custom = (await _p).getString(_kEmergencyNumber);
    if (custom != null && custom.trim().isNotEmpty) return custom.trim();
    return (await getCountry()).emergencyNumber;
  }

  Future<void> setEmergencyNumber(String v) async =>
      (await _p).setString(_kEmergencyNumber, v.trim());

  // --- Country (drives the default public emergency number) ---

  Future<Country> getCountry() async =>
      countryByCode((await _p).getString(_kCountry) ?? "IN");

  Future<void> setCountry(String code) async =>
      (await _p).setString(_kCountry, code);

  // --- Unlock pattern (covert silent activation) ---

  /// Pattern stored as the ordered list of dot indices (0-8 on a 3x3 grid).
  Future<List<int>> getPattern() async {
    final raw = (await _p).getString(_kPattern);
    if (raw == null || raw.isEmpty) return <int>[];
    return raw.split(",").map((e) => int.tryParse(e) ?? -1).where((e) => e >= 0).toList();
  }

  Future<void> setPattern(List<int> dots) async =>
      (await _p).setString(_kPattern, dots.join(","));

  Future<bool> hasPattern() async => (await getPattern()).isNotEmpty;

  // --- Voice language (locale used for secret-phrase recognition) ---

  Future<String> getVoiceLocale() async =>
      (await _p).getString(_kLocale) ?? "en-IN";

  Future<void> setVoiceLocale(String code) async =>
      (await _p).setString(_kLocale, code);

  Future<String> getUserName() async =>
      (await _p).getString(_kName) ?? "Aegis User";

  Future<void> setUserName(String v) async => (await _p).setString(_kName, v);

  Future<String> getUserEmail() async =>
      (await _p).getString(_kEmail) ?? "";

  Future<void> setUserEmail(String v) async => (await _p).setString(_kEmail, v);

  // --- Onboarding / account state ---

  Future<bool> isOnboarded() async => (await _p).getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool v) async => (await _p).setBool(_kOnboarded, v);

  Future<bool> termsAccepted() async => (await _p).getBool(_kTerms) ?? false;
  Future<void> setTermsAccepted(bool v) async =>
      (await _p).setBool(_kTerms, v);

  Future<bool> meshConsent() async => (await _p).getBool(_kMesh) ?? false;
  Future<void> setMeshConsent(bool v) async => (await _p).setBool(_kMesh, v);

  /// Index into [kDecoySongs] of the song that acts as the covert trigger.
  Future<int> getTriggerSongIndex() async =>
      (await _p).getInt(_kTriggerSong) ?? 0;
  Future<void> setTriggerSongIndex(int v) async =>
      (await _p).setInt(_kTriggerSong, v);

  /// How many taps on the trigger song reveal the command center.
  Future<int> getTapsToReveal() async =>
      (await _p).getInt(_kTaps) ?? AegisConfig.tapsToReveal;
  Future<void> setTapsToReveal(int v) async => (await _p).setInt(_kTaps, v);

  // --- DTN (Delay-Tolerant Networking) store-and-forward queue ---

  Future<List<String>> getDtnQueue() async =>
      (await _p).getStringList(_kDtnQueue) ?? <String>[];

  Future<void> enqueueDtn(String packetJson) async {
    final prefs = await _p;
    final q = prefs.getStringList(_kDtnQueue) ?? <String>[];
    q.add(packetJson);
    await prefs.setStringList(_kDtnQueue, q);
  }

  Future<void> setDtnQueue(List<String> q) async =>
      (await _p).setStringList(_kDtnQueue, q);

  Future<void> clearDtnQueue() async => (await _p).remove(_kDtnQueue);

  // --- Pending evidence-file uploads (audio held offline for forwarding) ---
  // Each entry is "sessionId|localPath".

  static const _kEvidenceQueue = "aegis_evidence_queue";

  Future<List<String>> getEvidenceQueue() async =>
      (await _p).getStringList(_kEvidenceQueue) ?? <String>[];

  Future<void> enqueueEvidence(String sessionId, String path) async {
    final prefs = await _p;
    final q = prefs.getStringList(_kEvidenceQueue) ?? <String>[];
    q.add("$sessionId|$path");
    await prefs.setStringList(_kEvidenceQueue, q);
  }

  Future<void> setEvidenceQueue(List<String> q) async =>
      (await _p).setStringList(_kEvidenceQueue, q);
}
