/// Non-secret build configuration, similar in purpose to Laravel config files.
abstract final class AppConfig {
  static const appName = 'GreenRide';
  static const currencyCode = 'LKR';
  static const accessTokenStorageKey = 'greenride.access_token';

  // The Laravel project runs locally at this Laragon host by default.
  // Override with --dart-define=API_BASE_URL=... when using another target:
  //   Android emulator + `php artisan serve`: http://10.0.2.2:8000/api/v1
  //   iOS simulator/desktop + `php artisan serve`: http://127.0.0.1:8000/api/v1
  //   production: https://greenride.yoshanimalisha.live/api/v1
  //   local: https://greenride-api.test/api/v1
  // Never put passwords, Laravel APP_KEY, or user tokens in build configuration.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://greenride.yoshanimalisha.live/api/v1',
  );
}
