import 'package:flutter/material.dart';

import '../../core/brand.dart';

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
  static const Color page = Brand.page;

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

/// The gradient header used on catalogue cards and on the hall hero.
class HallBanner extends StatelessWidget {
  const HallBanner({
    super.key,
    required this.name,
    this.height = 132,
    this.badge,
    this.radius = const BorderRadius.vertical(top: Radius.circular(16)),
  });

  final String name;
  final double height;
  final Widget? badge;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final colors = HallPalette.forName(name);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: colors,
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _RingPainter(color: Colors.white.withValues(alpha: 0.10))),
          ),
          Center(
            child: Container(
              width: height * 0.42,
              height: height * 0.42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              alignment: Alignment.center,
              child: Text(
                HallPalette.initials(name),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: height * 0.17,
                ),
              ),
            ),
          ),
          if (badge != null) PositionedDirectional(top: 12, start: 12, child: badge!),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final center = Offset(size.width * 0.82, size.height * 0.18);
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(center, 26.0 * i, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.color != color;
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
