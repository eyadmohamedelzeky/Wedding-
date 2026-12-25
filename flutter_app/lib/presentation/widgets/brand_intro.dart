import 'package:flutter/material.dart';

import '../../core/brand.dart';
import 'brand_mark.dart';

/// The animated intro that plays once after the native splash: the mark scales
/// and fades in over the brand gradient, holds, then fades out and hands off to
/// the app.
///
/// Timing lives here and nowhere else - change the constants below to tune it.
/// Total is 1.15s, under the ~1.2s budget. No animation package: one
/// AnimationController.
///
/// [freezeAt] pins a single frame (0..1 of the timeline) instead of playing.
/// The demo build uses it to photograph the intro; a normal build never does.
class BrandIntro extends StatefulWidget {
  const BrandIntro({super.key, required this.onDone, this.freezeAt});

  final VoidCallback onDone;
  final double? freezeAt;

  /// Mark fades and scales in.
  static const Duration scaleIn = Duration(milliseconds: 550);

  /// Mark holds, fully visible.
  static const Duration hold = Duration(milliseconds: 350);

  /// Everything fades out and the app takes over.
  static const Duration fadeOut = Duration(milliseconds: 250);

  static const Duration total = Duration(milliseconds: 1150);

  @override
  State<BrandIntro> createState() => _BrandIntroState();
}

class _BrandIntroState extends State<BrandIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: BrandIntro.total);

  @override
  void initState() {
    super.initState();
    if (widget.freezeAt != null) return;
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.freezeAt != null) return;
    // Respect the platform's reduce-motion setting: skip straight to the app.
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion && _controller.status != AnimationStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.freezeAt != null) {
      return _Frame(t: widget.freezeAt!.clamp(0.0, 1.0));
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _Frame(t: _controller.value),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.t});

  /// Position on the timeline, 0..1 of [BrandIntro.total].
  final double t;

  @override
  Widget build(BuildContext context) {
    final elapsed = t * BrandIntro.total.inMilliseconds;
    final inMs = BrandIntro.scaleIn.inMilliseconds;
    final outStart =
        inMs + BrandIntro.hold.inMilliseconds;

    final appear = Curves.easeOutCubic.transform(
      (elapsed / inMs).clamp(0.0, 1.0),
    );
    final leave = Curves.easeIn.transform(
      ((elapsed - outStart) / BrandIntro.fadeOut.inMilliseconds).clamp(0.0, 1.0),
    );

    final markOpacity = (appear * (1 - leave)).clamp(0.0, 1.0);
    final scale = 0.82 + 0.18 * appear + 0.04 * leave;

    return ColoredBox(
      color: Brand.violetDeep,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: Brand.gradient),
        child: Center(
          child: Opacity(
            opacity: markOpacity,
            child: Transform.scale(
              scale: scale,
              child: const BrandMark(size: 168),
            ),
          ),
        ),
      ),
    );
  }
}
