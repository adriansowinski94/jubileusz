/// Konfiguracja wstrzykiwana przy budowaniu:
/// `flutter run --dart-define-from-file=config.json`
/// Plik config.json jest w .gitignore (wzór: config.example.json).
class AppConfig {
  const AppConfig._();

  /// Zgodna z `version` w pubspec.yaml (pilnuje tego test).
  static const version = '0.5.0';

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'JubileuszApp',
  );

  /// Adres wersji web – trafia do kodu QR dla telefonów.
  static const webUrl = String.fromEnvironment(
    'APP_WEB_URL',
    defaultValue: 'https://jubileusz.pages.dev',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
