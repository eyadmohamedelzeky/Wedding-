/// Where the API lives.
///
/// Set it at build time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000
///
/// Defaults to localhost, which is right for the web build and the iOS
/// simulator. On the Android emulator `localhost` is the emulator itself, so
/// pass 10.0.2.2 (the host machine) instead:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static const Duration requestTimeout = Duration(seconds: 20);
}
