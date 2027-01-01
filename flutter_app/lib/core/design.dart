import 'package:flutter/material.dart';

/// The product's design tokens.
///
/// One direction: a premium hospitality look. Deep near-black surfaces, warm
/// off-white type, and a single gold accent that marks price, selection and the
/// one action on a screen. Photography carries the venues; the interface stays
/// quiet around it.
class Tone {
  const Tone._();

  // Type.
  static const Color ink = Color(0xFFF6F1E7);
  static const Color inkSoft = Color(0xFFD6CFC0);
  static const Color muted = Color(0xFFA39B8A);
  static const Color faint = Color(0xFF7A7364);

  // Surfaces.
  static const Color page = Color(0xFF0A0C10);
  static const Color surface = Color(0xFF12151B);
  static const Color surfaceSunken = Color(0xFF181C24);
  static const Color surfaceRaised = Color(0xFF1D222B);
  static const Color line = Color(0xFF262C36);

  // Meaning.
  static const Color accent = Color(0xFFD8A657);
  static const Color accentDeep = Color(0xFFB4832F);
  static const Color onAccent = Color(0xFF14100A);
  static const Color success = Color(0xFF4CAF8E);
  static const Color warning = Color(0xFFD89A45);
  static const Color danger = Color(0xFFE0705F);

  static Color tint(Color base, [double alpha = 0.14]) =>
      Color.alphaBlend(base.withValues(alpha: alpha), surface);

  // Shape.
  static const double radiusCard = 18;
  static const double radiusControl = 14;
  static const double radiusPill = 999;

  // Spacing scale.
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s7 = 32;
  static const double s8 = 40;

  // Fonts.
  static const String display = 'PlayfairDisplay';
  static const String text = 'Cairo';
  static const List<String> arabicFallback = <String>['Cairo'];
}

/// The type scale. Display sizes are large and tight so a screen has one clear
/// voice; body and labels are calm and small.
class TypeScale {
  const TypeScale._();

  static const TextTheme text = TextTheme(
    displayLarge: TextStyle(fontSize: 40, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -1.0, color: Tone.ink, fontFamily: Tone.display, fontFamilyFallback: Tone.arabicFallback),
    displayMedium: TextStyle(fontSize: 34, height: 1.12, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: Tone.ink, fontFamily: Tone.display, fontFamilyFallback: Tone.arabicFallback),
    displaySmall: TextStyle(fontSize: 28, height: 1.16, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: Tone.ink, fontFamily: Tone.display, fontFamilyFallback: Tone.arabicFallback),
    headlineMedium: TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: Tone.ink, fontFamily: Tone.display, fontFamilyFallback: Tone.arabicFallback),
    headlineSmall: TextStyle(fontSize: 21, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: Tone.ink, fontFamily: Tone.display, fontFamilyFallback: Tone.arabicFallback),
    titleLarge: TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w700, color: Tone.ink, fontFamily: Tone.text),
    titleMedium: TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w600, color: Tone.ink, fontFamily: Tone.text),
    bodyLarge: TextStyle(fontSize: 15, height: 1.5, color: Tone.inkSoft, fontFamily: Tone.text),
    bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: Tone.inkSoft, fontFamily: Tone.text),
    bodySmall: TextStyle(fontSize: 13, height: 1.45, color: Tone.muted, fontFamily: Tone.text),
    labelLarge: TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: 0.2, color: Tone.ink, fontFamily: Tone.text),
    labelMedium: TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: Tone.muted, fontFamily: Tone.text),
    labelSmall: TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Tone.faint, fontFamily: Tone.text),
  );
}
