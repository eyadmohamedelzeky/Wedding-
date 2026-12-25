import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the session token and the language choice between launches.
class TokenStorage {
  TokenStorage({this.preferences});

  static const String _tokenKey = 'whs_token';
  static const String _localeKey = 'whs_locale';

  SharedPreferences? preferences;

  Future<SharedPreferences> get _prefs async =>
      preferences ??= await SharedPreferences.getInstance();

  Future<String?> readToken() async => (await _prefs).getString(_tokenKey);

  Future<void> writeToken(String token) async => (await _prefs).setString(_tokenKey, token);

  Future<void> clearToken() async => (await _prefs).remove(_tokenKey);

  Future<String?> readLocale() async => (await _prefs).getString(_localeKey);

  Future<void> writeLocale(String code) async => (await _prefs).setString(_localeKey, code);
}
