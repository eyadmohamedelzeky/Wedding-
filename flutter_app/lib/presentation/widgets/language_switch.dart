import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/design.dart';
import '../blocs/locale_cubit.dart';

/// A visible language control: two segments, the active one in ink. Shown on the
/// login screen and in the app bar, so the language is never a hidden setting.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key, this.compact = false});

  /// Compact drops the label text and shows only the language code.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<LocaleCubit>();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Tone.surface,
        borderRadius: BorderRadius.circular(Tone.radiusPill),
        border: Border.all(color: Tone.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Segment(
            label: compact ? 'AR' : 'العربية',
            selected: cubit.isArabic,
            onTap: () => cubit.setLocale(const Locale('ar')),
          ),
          _Segment(
            label: compact ? 'EN' : 'English',
            selected: !cubit.isArabic,
            onTap: () => cubit.setLocale(const Locale('en')),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Tone.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(Tone.radiusPill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Tone.onAccent : Tone.muted,
          ),
        ),
      ),
    );
  }
}
