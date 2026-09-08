/// Non-secret build configuration, similar in purpose to Laravel config files.
abstract final class AppConfig {
  static const appName = 'GreenRide';

  // Passed with --dart-define or --dart-define-from-file. Intentionally empty
  // until a backend is selected. The future API service must validate this
  // before making requests and require HTTPS for production.
  // Never put passwords, Laravel APP_KEY, or user tokens in build configuration.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
}
