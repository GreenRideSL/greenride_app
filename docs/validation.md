# Foundation, welcome, and onboarding validation

Navigation/layout follow-up (2026-09-10): signed-out startup again opens Welcome
and all three onboarding pages before Sign In/Register. Saved sessions bypass
the introduction. Auth forms now align to the top to remove the white band.
Static analysis and the updated debug APK build passed; no automated tests ran.

Authentication integration update (2026-09-10): static analysis, the Android
debug APK build, and the web release build passed. The APK is available at
`build/app/outputs/flutter-apk/app-debug.apk`. The live
API health endpoint returned HTTP 200, and Chrome preflight requests for JSON
login and Bearer-authenticated `/auth/me` returned HTTP 204 with the requested
headers allowed. These checks do not verify credentials, database connectivity,
token persistence, or a complete authenticated session. No accounts were
created and no automated tests were added or run for this integration. Older
test expectations below predate the new login-first startup and password policy.
See [authentication.md](authentication.md) for manual verification steps.

Historical foundation tooling checked on 2026-09-08; onboarding checked on 2026-09-09 in the
supplied Windows workspace.

| Check | Result |
| --- | --- |
| `flutter --version` | Flutter 3.47.2 stable, Dart 3.13.2 |
| `flutter doctor -v` | Flutter available; Android SDK not located |
| `flutter devices` | No Android target; Windows and browsers listed |
| `flutter pub get --offline` | Passed; lockfile regenerated after removing unused Cupertino icons |
| `flutter analyze` | Passed, no issues |
| `flutter test` | Passed, seven tests covering startup, onboarding order/back, controller bounds, and large-text interactions |
| Dart formatter check on `lib` and `test` | Passed, eleven Dart files |
| Chrome launch/navigation | Main welcome -> cycling introduction -> tracking -> impact, verified by browser clicks and screenshots; no runtime or asset-loading errors |
| Welcome visual review | Flutter-rendered 393x852 preview inspected with real fonts and bundled images |
| Parse Android XML resources/manifests | Passed |
| Android APK build | Passed with portrait activity configuration and refined launcher icons |
| Physical Android device launch | Not checked on a physical device |
| Laravel API integration | Not run: backend folder/URL not supplied; no client implemented |

The startup test confirms the application root opens the welcome screen. Layout
checks exercise 200% text scaling on a small portrait and a landscape viewport,
including scrolling to and invoking supplied button callbacks. The welcome
callback is connected to onboarding; only the final onboarding completion
callback awaits a destination. These tests do not prove real Android rendering, native
resource merging, network-policy enforcement, or API behavior. Those require an
Android build/device and a running backend in the next preparation stage.

After installing/configuring the Android SDK, run `flutter doctor -v`, connect a
device, then `flutter build apk --debug` and `flutter run -d ANDROID_DEVICE_ID`.

Portrait/icon update: the required NDK 28.2.13676358 and SDK Platform 36 are now
installed, and the debug APK builds. The startup test verifies the upright
portrait platform request. See [portrait and icon notes](portrait-and-icon.md)
for icon generation and large-screen orientation limitations.
