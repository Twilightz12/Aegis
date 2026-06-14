import 'package:flutter/material.dart';

/// Centralised dark, "luxury-tech" visual language for Aegis.
/// Near-black surfaces, platinum text, a cool cyan accent for trust, and red
/// reserved strictly for active-emergency states.
class AegisColors {
  AegisColors._();

  static const Color bg = Color(0xFF080A0D); // near-black canvas
  static const Color surface = Color(0xFF12151B); // cards
  static const Color surfaceHigh = Color(0xFF1B1F27); // elevated cards
  static const Color stroke = Color(0xFF252A33); // hairlines/borders

  static const Color platinum = Color(0xFFE9ECF2); // primary text
  static const Color muted = Color(0xFF8A93A3); // secondary text

  static const Color accent = Color(0xFF36D6C3); // teal/cyan — "secure"
  static const Color accentDim = Color(0xFF1E7E76);
  static const Color gold = Color(0xFFD9B873); // subtle premium highlight

  static const Color danger = Color(0xFFFF4D4D); // active emergency
  static const Color warn = Color(0xFFF5A623);

  static const LinearGradient shieldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A1F2A), Color(0xFF0A0C10)],
  );
}

class AegisTheme {
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AegisColors.bg,
      colorScheme: const ColorScheme.dark(
        surface: AegisColors.surface,
        primary: AegisColors.accent,
        secondary: AegisColors.gold,
        error: AegisColors.danger,
        onPrimary: Color(0xFF03100E),
        onSurface: AegisColors.platinum,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AegisColors.platinum,
        displayColor: AegisColors.platinum,
      ),
      cardTheme: CardThemeData(
        color: AegisColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AegisColors.stroke, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AegisColors.bg,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AegisColors.platinum,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AegisColors.surfaceHigh,
        hintStyle: const TextStyle(color: AegisColors.muted),
        labelStyle: const TextStyle(color: AegisColors.muted),
        helperStyle: const TextStyle(color: AegisColors.muted, fontSize: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AegisColors.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AegisColors.accent, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AegisColors.accent,
          foregroundColor: const Color(0xFF03100E),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontWeight: FontWeight.w700, letterSpacing: 1),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AegisColors.platinum,
          side: const BorderSide(color: AegisColors.stroke),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AegisColors.accent
                : AegisColors.muted),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AegisColors.accentDim
                : AegisColors.surfaceHigh),
      ),
      dividerTheme: const DividerThemeData(
          color: AegisColors.stroke, thickness: 1, space: 1),
    );
  }

  /// Spaced, elegant wordmark style ("A E G I S").
  static const TextStyle wordmark = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: 14,
    color: AegisColors.platinum,
  );

  static const TextStyle tagline = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    letterSpacing: 5,
    color: AegisColors.muted,
  );
}
