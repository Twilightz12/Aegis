/// A track shown in the decoy music library. One of these (chosen by the user
/// during onboarding) doubles as the covert reveal trigger.
class DecoySong {
  final String title;
  final String artist;
  final String duration;
  const DecoySong(this.title, this.artist, this.duration);
}

/// The decoy library. Shared by onboarding (to pick a trigger) and the home
/// screen (to render the list).
const List<DecoySong> kDecoySongs = [
  DecoySong("Night Drive", "LoFi Beats", "3:42"),
  DecoySong("Focus Mix", "Deep Work", "5:11"),
  DecoySong("Summer Hits", "Trending Now", "2:58"),
  DecoySong("Rainy Mornings", "Ambient", "4:20"),
  DecoySong("City Lights", "Synthwave", "3:33"),
  DecoySong("Acoustic Soul", "Unplugged", "4:07"),
  DecoySong("Midnight Jazz", "Late Hours", "6:02"),
  DecoySong("Golden Hour", "Indie Pop", "3:18"),
];

/// Central configuration for the Aegis stealth emergency system.
///
/// In a production build these defaults are overridden by values the user
/// configures during covert setup (see [SecretStore]). They live here so the
/// demo has sane out-of-the-box behaviour.
class AegisConfig {
  AegisConfig._();

  /// Default covert voice activation phrase. The user can change this in
  /// the hidden setup screen. Matching is case-insensitive and "contains"
  /// based so natural speech around the phrase still triggers.
  static const String defaultSecretPhrase = "the weather is nice today";

  /// Number of taps on the decoy music list required to reveal the hidden
  /// command center.
  static const int tapsToReveal = 5;

  /// Max time window (ms) between taps for them to count toward the reveal
  /// sequence. Taps spaced further apart reset the counter — this keeps the
  /// reveal gesture deliberate and hard to trigger by accident.
  static const int tapWindowMs = 3000;

  /// Default emergency contacts used for the SMS fallback layer.
  /// Replace with real numbers (E.164, e.g. +9198XXXXXXXX) for the demo.
  static const List<String> defaultEmergencyContacts = <String>[
    "+910000000000",
  ];

  /// Battery percentage below which Ultra Survival Mode engages.
  static const int survivalModeThreshold = 20;

  /// Normal live-location update interval (seconds).
  static const int normalLocationIntervalSec = 15;

  /// Survival-mode live-location update interval (seconds) — slower GPS
  /// cycling to conserve power.
  static const int survivalLocationIntervalSec = 120;

  /// Firestore root collection for emergency sessions.
  static const String sosCollection = "sos_sessions";

  /// Firestore subcollection for the live location trail.
  static const String trailSubcollection = "trail";
}
