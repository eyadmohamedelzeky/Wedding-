import 'package:flutter/material.dart';

import '../../core/design.dart';

/// A slim progress meter that fills from the reading edge. LinearProgressIndicator
/// already follows the ambient text direction, so no mirroring is applied here.
class ProgressMeter extends StatelessWidget {
  const ProgressMeter({
    super.key,
    required this.value,
    this.color = Tone.accent,
    this.height = 8,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        minHeight: height,
        value: value.clamp(0.0, 1.0),
        backgroundColor: Tone.surfaceSunken,
        color: color,
      ),
    );
  }
}
