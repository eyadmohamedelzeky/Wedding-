import 'package:flutter/material.dart';

/// The product's design tokens.
///
/// One direction: an ink-and-paper product. Near-black ink for text and primary
/// actions, a cool neutral page, white surfaces held by hairline borders instead
/// of shadows, and the brand violet used only where it means something (the
/// mark, selection, active states). Restrained colour, generous spacing, a real
/// type scale.
class Tone {
  const Tone._();

  // Text and actions.
  static const Color ink = Color(0xFF0B1220);
  static const Color inkSoft = Color(0xFF334155);
  static const Color muted = Color(0xFF64748B);
  static const Color faint = Color(0xFF94A3B8);

  // Surfaces.
  static const Color page = Color(0xFFF4F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSunken = Color(0xFFEEF0F3);
  static const Color line = Color(0xFFE2E5EA);

  // Meaning.
  static const Color accent = Color(0xFF6D28D9);
  static const Color success = Color(0xFF0F766E);
  static const Color warning = Color(0xFFB45309);
  static const Color danger = Color(0xFFB42318);

  static Color tint(Color base, [double alpha = 0.08]) =>
      Color.alphaBlend(base.withValues(alpha: alpha), surface);

  // Shape.
  static const double radiusCard = 14;
  static const double radiusControl = 12;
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
}

/// The type scale: five steps, no more. Headings are tight and dark, body is
/// calm, labels are small and spaced for scanning.
class TypeScale {
  const TypeScale._();

  static const TextTheme text = TextTheme(
    displaySmall: TextStyle(fontSize: 30, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: Tone.ink),
    headlineSmall: TextStyle(fontSize: 23, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: Tone.ink),
    titleLarge: TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600, color: Tone.ink),
    titleMedium: TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w600, color: Tone.ink),
    bodyLarge: TextStyle(fontSize: 15, height: 1.5, color: Tone.inkSoft),
    bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: Tone.inkSoft),
    bodySmall: TextStyle(fontSize: 13, height: 1.45, color: Tone.muted),
    labelLarge: TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: 0.1, color: Tone.ink),
    labelMedium: TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: 0.4, color: Tone.muted),
    labelSmall: TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: Tone.faint),
  );
}
