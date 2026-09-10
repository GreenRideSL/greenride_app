/// Non-secret build configuration, similar in purpose to Laravel config files.
abstract final class AppConfig {
  static const appName = 'GreenRide';

  // Override with --dart-define=API_BASE_URL=https://.../api/v1.
  // Never put passwords, Laravel APP_KEY, or user tokens in build configuration.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://greenride-eucjfva6ewepf6cx.centralindia-01.azurewebsites.net/api/v1',
  );
}
