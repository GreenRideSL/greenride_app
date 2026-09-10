# GreenRide authentication

The app now connects to the supplied Laravel API. It implements authentication
only; the signed-in screen is temporary and shows the user's name, email,
logged-in status, and a Log Out button using the existing sunset photograph,
white card, and GreenRide colors.

## 1. Startup and navigation

`lib/app.dart` creates one `SessionController` for the application's lifetime.
It first displays a restoring-session state. A valid saved token is checked
with `GET /auth/me` and opens the session screen. A signed-out launch starts
Welcome, then the cycling introduction, Track Your Rides, Make an Impact,
and finally Sign In. The Register tab opens registration; its Sign In link
returns to login. Android Back follows the introductory pages in reverse.

This follows the latest request to restore onboarding before authentication.
Both auth forms align to the top so the header photo reaches the screen's top
edge; short forms are no longer vertically centered inside the viewport.

A successful login or registration replaces the navigation stack with the
temporary signed-in screen. Registration already returns a token, so it does
not trigger another login request. Successful logout clears that stack and
returns to Sign In. Android Back cannot reopen a submitted registration form
or a previously authenticated screen.

## 2. How this maps to Laravel MVC

| File | Responsibility | Laravel comparison |
| --- | --- | --- |
| `lib/models/auth_user.dart` | Typed user data: id, name, email | A small DTO made from your API Resource JSON |
| `lib/controllers/auth_controller.dart` | Form mode, local validation, field errors, loading, cooldown | Form Request validation plus interactive form state |
| `lib/controllers/session_controller.dart` | Restore, authenticate, save session, logout | Application authentication logic; uses a Bearer token instead of a browser session cookie |
| `lib/services/auth_api.dart` | HTTPS requests and safe response parsing | An HTTP client calling your Laravel routes |
| `lib/views/auth/auth_screen.dart` | Sign In/Register Material inputs and layout | Blade form markup, updated by Flutter when state changes |
| `lib/views/auth/session_screen.dart` | Temporary landing and restore/retry states | A small authenticated Blade page |

Flutter keeps controllers alive across interactions. `notifyListeners()` asks
the view to rebuild when state changes; `dispose()` releases timers/listeners
when their owning view or app closes. The view never reads or displays tokens.

## 3. Requests and storage

The base URL is defined once in `lib/core/config/app_config.dart`. The supplied
Azure HTTPS address is the default; no environment file is needed to run it.
Override it only when using another deployment:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-host.example/api/v1
```

The project had no HTTP or secure-storage tool, so it now uses
[`http`](https://pub.dev/packages/http) and
[`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage).
On Android the latter uses platform-backed key protection and encrypted token
storage. Only the full opaque token is saved, under `greenride.access_token`.
Passwords are never persisted or trimmed. User data lives in memory and is
restored from `/auth/me` on the next launch.

The API service sends `Accept: application/json`, JSON content headers when
needed, and the Bearer header only for `/auth/me` and `/auth/logout`. It does
not request cookies, CSRF tokens, or refresh tokens. Redirects and automatic
POST retries are disabled. Requests time out after 25 seconds.

Android backup is disabled to avoid restoring encrypted data without its device
keys. Storage errors are reported rather than silently erasing the saved token.
The secure-storage plugin requires compile SDK 37, now configured in Gradle;
this does not set the minimum supported Android version to 37.

## 4. Error behavior

- Registration follows the API policy: 12+ characters, uppercase and lowercase,
  number, symbol, at most 72 UTF-8 bytes, and no null bytes. Login requires a
  password but does not impose registration strength rules.
- Laravel's `422 errors` map appears beside the corresponding fields. Message
  arrays are retained and displayed in the inline error area. Editing a field clears its old
  server errors. Confirmation mismatches under `password` stay mapped there.
- Login `401` displays "Invalid email or password." It does not invalidate a
  different session or attempt restoration.
- Restoration `401` clears the saved session. Network errors, timeouts, `429`,
  and server failures retain it and show Try Again.
- Logout clears the local session only after HTTP 200 or 401. Failures remain
  retryable; the UI does not claim that the server revoked a token.
- `429 Retry-After` seconds disable resubmission and show a countdown. Switching
  between Sign In/Register does not reset it. If the header is missing or
  inaccessible, a generic wait-and-retry message is displayed.
- Duplicate submissions are disabled. Credentials and raw server responses
  are not logged. No account creation/login is automatically retried.

The existing Forgot and legal links keep their unavailable notices. No password
reset, social login, roles, or other API features were added.

## 5. Run and try it

Stop any old run, then launch again so the new native plugin is registered:

```powershell
flutter pub get
flutter run
```

For Chrome, use a stable origin so the browser can find the same encrypted
storage on restart:

```powershell
flutter run -d chrome --web-port=53035
```

The VS Code Chrome launch configuration also uses that port. Browser storage
depends on the same browser profile and origin being retained, and works on
localhost or HTTPS. Android provides the intended platform-backed persistence;
Chrome is useful for development and does not provide Android Keystore.

Manually register an account, confirm its name/email appear, restart to restore
it, then log out and confirm Back does not return to the signed-in screen. Also
try an incorrect password and a duplicate email. No credentials are embedded
in the app and the supplied example token is never used.

No automated tests were added for this integration or run, as requested. The
older welcome-first and placeholder-auth tests describe the previous behavior
and will need updating when automated testing resumes. One invalid property
access in an existing test was corrected solely to keep static analysis clean.

Validation completed: `flutter analyze`, `flutter build apk --debug`, and
`flutter build web` passed. The public health endpoint returned HTTP 200, and
browser preflight requests allowed JSON and Bearer headers. The debug APK is
`build/app/outputs/flutter-apk/app-debug.apk`. A real-account login, restoration,
and logout still need the manual checks above; no account was created during
implementation.
