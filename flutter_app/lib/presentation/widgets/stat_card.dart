import 'package:flutter/material.dart';

import '../../core/design.dart';

/// A metric tile: a tinted icon, the label, then the number in ink.
///
/// White surface, hairline border, no shadow: the number is the only thing
/// asking for attention. The colour lives in the icon tile, not the whole card.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tint,
    this.footnote,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? tint;

  /// Optional small line under the number, e.g. a period or a comparison.
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final color = tint ?? Tone.accent;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Tone.surface,
        borderRadius: BorderRadius.circular(Tone.radiusCard),
        border: Border.all(color: Tone.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Tone.tint(color, 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: Tone.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 24,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: Tone.ink,
              ),
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 6),
            Text(
              footnote!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Tone.faint),
            ),
          ],
        ],
      ),
    );
  }
}
