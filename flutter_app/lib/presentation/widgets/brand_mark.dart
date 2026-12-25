import 'package:flutter/material.dart';

import '../../core/brand.dart';

/// The mark: an arch (a hall doorway) on a step, with a sparkle.
///
/// Drawn from the same geometry as `assets/brand/app_icon.svg`, in a 1024
/// coordinate space, so the in-app mark and the launcher icon are one shape.
/// Vector, so it stays sharp at any size.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 96,
    this.archColor = Colors.white,
    this.sparkleColor = Brand.gold,
  });

  final double size;
  final Color archColor;
  final Color sparkleColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(archColor: archColor, sparkleColor: sparkleColor),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.archColor, required this.sparkleColor});

  final Color archColor;
  final Color sparkleColor;

  // Bounding box of the mark in the 1024 space, used to centre it optically.
  static const Rect _bounds = Rect.fromLTRB(286, 214, 834, 820);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _bounds.longestSide;
    canvas.save();
    canvas.translate(
      (size.width - _bounds.width * scale) / 2 - _bounds.left * scale,
      (size.height - _bounds.height * scale) / 2 - _bounds.top * scale,
    );
    canvas.scale(scale);

    final arch = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(316, 768)
      ..lineTo(316, 572)
      ..arcToPoint(const Offset(708, 572),
          radius: const Radius.circular(196), clockwise: true)
      ..lineTo(708, 768)
      ..lineTo(628, 768)
      ..lineTo(628, 624)
      ..arcToPoint(const Offset(396, 624),
          radius: const Radius.circular(116), clockwise: false)
      ..lineTo(396, 768)
      ..close();

    final step = Path()
      ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTRB(286, 772, 738, 820),
        const Radius.circular(24),
      ));

    final sparkle = Path()
      ..moveTo(748, 214)
      ..cubicTo(758, 268, 780, 290, 834, 300)
      ..cubicTo(780, 310, 758, 332, 748, 386)
      ..cubicTo(738, 332, 716, 310, 662, 300)
      ..cubicTo(716, 290, 738, 268, 748, 214)
      ..close();

    canvas.drawPath(arch, Paint()..color = archColor);
    canvas.drawPath(step, Paint()..color = archColor);
    canvas.drawPath(sparkle, Paint()..color = sparkleColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.archColor != archColor || old.sparkleColor != sparkleColor;
}
