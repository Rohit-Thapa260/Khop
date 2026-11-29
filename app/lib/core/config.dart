/// Build-time configuration. Point the app at your API with:
///   flutter run --dart-define=API_URL=http://192.168.1.10:3000
/// (use your computer's LAN IP so the phone can reach it; Android emulators use 10.0.2.2).
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000');
  static const version = '1.0.0';
  static const showDemoHint = bool.fromEnvironment('DEMO', defaultValue: true);
}
