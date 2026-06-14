/// Languages Aegis can listen for the secret phrase in.
///
/// Coverage goal: English + Hindi + the MAIN language of each Indian state
/// (deduplicated, since several states share a primary language). Locale codes
/// are BCP-47 (xx-IN) as expected by the on-device speech recognizer.
///
/// Note: on-device recognition support varies by phone. Well-supported by most
/// Google recognizers: English, Hindi, Bengali, Gujarati, Kannada, Malayalam,
/// Marathi, Tamil, Telugu, Urdu, Punjabi. Less consistently supported:
/// Assamese, Odia, Nepali, Konkani, Manipuri — the onboarding voice check
/// detects this and lets the user continue if their phone can't recognise one.
class VoiceLang {
  final String code; // e.g. ta-IN
  final String name; // English name
  final String nativeName; // endonym
  final String states; // example state(s) where it's the main language

  const VoiceLang(this.code, this.name, this.nativeName, this.states);
}

const List<VoiceLang> kVoiceLanguages = [
  VoiceLang("en-IN", "English", "English", "Pan-India / NE states"),
  VoiceLang("hi-IN", "Hindi", "हिन्दी", "UP, MP, Bihar, Rajasthan…"),
  VoiceLang("as-IN", "Assamese", "অসমীয়া", "Assam"),
  VoiceLang("bn-IN", "Bengali", "বাংলা", "West Bengal, Tripura"),
  VoiceLang("gu-IN", "Gujarati", "ગુજરાતી", "Gujarat"),
  VoiceLang("kn-IN", "Kannada", "ಕನ್ನಡ", "Karnataka"),
  VoiceLang("kok-IN", "Konkani", "कोंकणी", "Goa"),
  VoiceLang("ml-IN", "Malayalam", "മലയാളം", "Kerala"),
  VoiceLang("mni-IN", "Manipuri (Meitei)", "ꯃꯩꯇꯩꯂꯣꯟ", "Manipur"),
  VoiceLang("mr-IN", "Marathi", "मराठी", "Maharashtra"),
  VoiceLang("ne-NP", "Nepali", "नेपाली", "Sikkim"),
  VoiceLang("or-IN", "Odia", "ଓଡ଼ିଆ", "Odisha"),
  VoiceLang("pa-IN", "Punjabi", "ਪੰਜਾਬੀ", "Punjab"),
  VoiceLang("ta-IN", "Tamil", "தமிழ்", "Tamil Nadu"),
  VoiceLang("te-IN", "Telugu", "తెలుగు", "Andhra Pradesh, Telangana"),
  VoiceLang("ur-IN", "Urdu", "اردو", "Jammu & Kashmir"),
];

VoiceLang voiceLangByCode(String code) => kVoiceLanguages.firstWhere(
    (l) => l.code == code,
    orElse: () => kVoiceLanguages.first);
