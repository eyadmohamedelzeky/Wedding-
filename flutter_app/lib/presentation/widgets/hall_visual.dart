import 'package:flutter/material.dart';

import '../../core/design.dart';

/// The visual language shared with the web app: the same violet, the same
/// rounded cards, and the same gradient treatment for a hall's artwork.
///
/// A hall has no photo, so it gets a deterministic gradient derived from its
/// name plus its initial. The same hall always looks the same, and two halls
/// side by side do not look identical.
class HallPalette {
  const HallPalette._();

  static const Color violet = Color(0xFF6D28D9);
  static const Color deep = Color(0xFF4C1D95);
  static const Color gold = Color(0xFFC9A227);
  static const Color page = Tone.page;

  static const List<List<Color>> gradients = [
    [Color(0xFF7C3AED), Color(0xFF4C1D95)],
    [Color(0xFF0F766E), Color(0xFF134E4A)],
    [Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
    [Color(0xFFB45309), Color(0xFF7C2D12)],
    [Color(0xFFBE185D), Color(0xFF831843)],
  ];

  static List<Color> forName(String name) {
    if (name.isEmpty) return gradients.first;
    var hash = 0;
    for (final unit in name.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return gradients[hash % gradients.length];
  }

  static String initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final words = trimmed.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return '?';

    // Arabic letters join, so two initials would read as one word. Use the
    // first letter of the first meaningful word, skipping the article "ال".
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(trimmed)) {
      final word = words.first;
      final stripped = word.startsWith('ال') && word.characters.length > 3 ? word.substring(2) : word;
      return stripped.characters.first;
    }

    if (words.length == 1) return words.first.characters.first.toUpperCase();
    return (words[0].characters.first + words[1].characters.first).toUpperCase();
  }
}

/// Real venue photography for hall cards and hall heroes.
///
/// The backend has no image upload yet, so a hall picks a photo deterministically
/// from a small bundled set: the same hall always shows the same room, and two
/// halls side by side do not look identical. The photos are placeholder venue
/// photography (Pexels, free licence) and are meant to be replaced by the
/// business's own pictures once uploads exist.
class HallPhotos {
  const HallPhotos._();

  static const List<String> assets = <String>[
    'assets/photos/venue1.jpg',
    'assets/photos/venue2.jpg',
    'assets/photos/venue3.jpg',
    'assets/photos/venue4.jpg',
    'assets/photos/venue5.jpg',
    'assets/photos/venue6.jpg',
  ];

  static String forName(String name) {
    if (name.isEmpty) return assets.first;
    var hash = 0;
    for (final unit in name.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return assets[hash % assets.length];
  }
}

/// A hall's photo header: the room, a soft dark scrim so type stays readable,
/// and room for a badge (price, discount, status).
class HallBanner extends StatelessWidget {
  const HallBanner({
    super.key,
    required this.name,
    this.height = 180,
    this.badge,
    this.radius = const BorderRadius.vertical(top: Radius.circular(18)),
    this.photo,
  });

  final String name;
  final double height;
  final Widget? badge;
  final BorderRadius radius;
  final String? photo;

  @override
  Widget build(BuildContext context) {
    final asset = photo ?? HallPhotos.forName(name);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(asset, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [Color(0x1A000000), Color(0xCC05070A)],
                  stops: [0.25, 1.0],
                ),
              ),
            ),
            if (badge != null) PositionedDirectional(top: 12, start: 12, child: badge!),
          ],
        ),
      ),
    );
  }
}

/// Keeps content readable on a wide screen instead of stretching a single
/// column across the whole window.
class ContentFrame extends StatelessWidget {
  const ContentFrame({super.key, required this.child, this.maxWidth = 1120});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
