import 'package:flutter/material.dart';

/// One place for the brand: the violet, the deep violet the icon and splash
/// are built from, the gold accent in the mark, and the page colour.
///
/// The same values live in `assets/brand/*.svg` (the icon, the splash and the
/// in-app mark are all drawn from `tool/generate_brand_assets.py`), so changing
/// the brand means changing both this file and that script.
class Brand {
  const Brand._();

  /// Primary violet - buttons, the active destination, the mark's background.
  static const Color violet = Color(0xFF6D28D9);

  /// Top-left of the icon and intro gradient.
  static const Color violetBright = Color(0xFF7C3AED);

  /// Bottom-right of the gradient; also the splash background.
  static const Color violetDeep = Color(0xFF4C1D95);

  /// The sparkle in the mark.
  static const Color gold = Color(0xFFFCD34D);

  /// The app background: a warm ivory rather than the old grey-lavender.
  /// Light enough that white cards separate from it on elevation alone, and
  /// warm enough to read as premium next to the violet rather than clinical.
  static const Color page = Color(0xFFF9F4EC);

  /// Slightly deeper ivory for surfaces that sit *on* the page (filter bars).
  static const Color pageSunken = Color(0xFFF3EBDD);

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [violetBright, violetDeep],
  );
}
