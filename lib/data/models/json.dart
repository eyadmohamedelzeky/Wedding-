import 'dart:convert';

/// Small, forgiving readers for the JSON the API sends.
///
/// The API is the source of truth for field names; these helpers only guard
/// against nulls and the one place where a list can arrive as a JSON string
/// (hall amenities), so a single odd row cannot crash a screen.
int asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double asDouble(Object? value, [double fallback = 0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

String asString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  return value is String ? value : '$value';
}

String? asStringOrNull(Object? value) {
  if (value == null) return null;
  final text = value is String ? value : '$value';
  return text.isEmpty ? null : text;
}

bool asBool(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is String) return value == 'true';
  if (value is num) return value != 0;
  return fallback;
}

DateTime? asDate(Object? value) {
  final text = asStringOrNull(value);
  if (text == null) return null;
  return DateTime.tryParse(text)?.toLocal();
}

List<String> asStringList(Object? value) {
  if (value is List) {
    return value.map(asString).where((item) => item.isNotEmpty).toList();
  }
  if (value is String && value.isNotEmpty) {
    final trimmed = value.trim();
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          return decoded.map(asString).where((item) => item.isNotEmpty).toList();
        }
      } catch (_) {
        return const <String>[];
      }
    }
    return <String>[trimmed];
  }
  return const <String>[];
}

Map<String, dynamic> asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, item) => MapEntry('$key', item));
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> asMapList(Object? value) {
  if (value is List) return value.map(asMap).toList();
  return const <Map<String, dynamic>>[];
}
