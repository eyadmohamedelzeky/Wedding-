import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

/// Locale-aware money, dates and numbers.
///
/// Arabic gets Arabic-Indic digits, the Egyptian pound symbol and Arabic month
/// names; English gets Latin digits and "EGP". One place decides this so a
/// screen can never mix the two.
class AppFormat {
  AppFormat(this.locale, {required this.currencyLabel});

  final Locale locale;
  final String currencyLabel;

  bool get isArabic => locale.languageCode == 'ar';
  String get _tag => isArabic ? 'ar_EG' : 'en_US';

  static AppFormat of(BuildContext context, {required String currencyLabel}) =>
      AppFormat(Localizations.localeOf(context), currencyLabel: currencyLabel);

  String number(num value) => NumberFormat.decimalPattern(_tag).format(value);

  /// Cents in, money string out: 2800000 -> "٢٨٬٠٠٠ ج.م" in Arabic.
  String money(int cents) => '${number(cents / 100)} $currencyLabel';

  String percent(num fraction) =>
      NumberFormat.decimalPercentPattern(locale: _tag, decimalDigits: 0).format(fraction);

  String date(DateTime? value) {
    if (value == null) return '';
    return DateFormat.yMMMd(_tag).format(value);
  }

  String shortDate(DateTime? value) {
    if (value == null) return '';
    return DateFormat('d MMM', _tag).format(value);
  }
}
