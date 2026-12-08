/// Configuration de l'app, lue à la compilation.
///
/// Exemple : `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080`
class AppConfig {
  const AppConfig._();

  /// Par défaut, 10.0.2.2 est l'adresse de la machine hôte vue depuis l'émulateur Android
  /// (l'API Go écoute sur le port 8080 par défaut).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
