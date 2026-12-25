import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/token_storage.dart';

/// The app language, remembered between launches.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit({required this.storage, Locale initial = const Locale('en')}) : super(initial);

  final TokenStorage storage;

  static const List<Locale> supported = [Locale('en'), Locale('ar')];

  Future<void> load() async {
    final saved = await storage.readLocale();
    if (saved == null) return;
    final match = supported.where((locale) => locale.languageCode == saved);
    if (match.isNotEmpty) emit(match.first);
  }

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode == state.languageCode) return;
    emit(locale);
    await storage.writeLocale(locale.languageCode);
  }

  Future<void> toggle() =>
      setLocale(state.languageCode == 'ar' ? const Locale('en') : const Locale('ar'));

  bool get isArabic => state.languageCode == 'ar';
}
