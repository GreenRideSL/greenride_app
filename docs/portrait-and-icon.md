# Portrait orientation and launcher icon

The app requests upright portrait orientation before its first Flutter frame in
`lib/main.dart`. `WidgetsFlutterBinding.ensureInitialized()` makes platform
services available, and `await SystemChrome.setPreferredOrientations(...)` applies
`DeviceOrientation.portraitUp` before `runApp()`.

The Android activity also sets `android:screenOrientation="portrait"` in
`android/app/src/main/AndroidManifest.xml`. This declares the preference from
native launch, before Dart starts. It applies to all screens in that activity.
No MVC model/controller change is needed: this is application configuration.

Android 16+ can ignore orientation restrictions on displays at least 600 dp wide.
Chrome desktop windows remain resizable. The responsive layouts remain useful on
those platforms. See [Flutter's orientation limitations](https://api.flutter.dev/flutter/services/SystemChrome/setPreferredOrientations.html).

## Refined icon

Source artwork is saved at `assets/icons/greenride_icon.png` (1254 x 1254 PNG with
real transparency). The user's G, cyclist, and leaf symbol was refined using the
built-in `image_gen` tool. No CLI/API image-generation fallback was used.
The exact generation prompt is recorded below.

`flutter_launcher_icons.yaml` configures the development-only icon generator:

- Standard Android launcher PNGs in `android/app/src/main/res/mipmap-*/ic_launcher.png`.
- Adaptive foreground and themed-icon layers in `android/app/src/main/res/drawable-*/`.
- Adaptive definition at `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`.
- Pale `#F6FBF4` adaptive background in Android's `values/colors.xml`.
- Chrome favicon and web manifest icons in `web/`.

The adaptive foreground and monochrome layers use 27% inset. The opaque artwork
was measured at a maximum radius of 31.72 dp within Android's 33 dp guaranteed
safe circle, preserving the leaf across launcher masks. Android chooses the outer
shape. Themed icons use the mark's alpha silhouette with system-selected colors.
See [Android adaptive icon guidance](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive).

To regenerate after replacing the source artwork:

```powershell
flutter pub get
dart run flutter_launcher_icons
```

The generator is a development dependency; it does not run inside the app.
In-app welcome/onboarding artwork remains separate from the launcher icon.

## Install the update

A debug APK was built at `build/app/outputs/flutter-apk/app-debug.apk`.
Install the rebuilt APK to see the launcher changes. Hot reload cannot update
Android launcher resources or the manifest. If your launcher temporarily shows
an old icon, close/reopen the launcher or restart the phone after installation;
a restart is not a normal requirement for compiling the app.

Validation: Flutter analysis and all seven tests passed, including a startup
check that the portrait request is sent. The Android debug APK build passed.
Physical rotation and launcher appearance still need a device check.

## Exact built-in image-generation prompt

Use case: logo-brand. Edit target/reference: the user's attached square GreenRide G cyclist leaf symbol. Refine this exact symbol into production-quality Android launcher icon artwork. Preserve identity: a bold open capital G curling around a simple cycling rider with two round wheels, one large upward-right leaf emerging from the top-right. Clean smooth vector-like curves, balanced stroke widths, simplified cyclist that reads at small size, perfectly round wheels, clear negative space around the bicycle, no unnecessary tiny details. Preserve forest-green through fresh leaf-green gradients, darkest green at lower left and fresh green at upper right. No wordmark, no text, no tagline, no added symbols. Output a square high-resolution PNG with a genuinely TRANSPARENT background, including all negative spaces inside G and bicycle wheels. No white matte, no shadows, no background tile, no circular frame, no pre-rounded corners. Center the entire emblem optically in the square, including the leaf; keep the artwork within the central 86% of canvas width and height with even generous transparent margins. All parts of the leaf and wheels must be intact and uncropped. This is the foreground artwork; Android will supply the icon mask and pale background.

