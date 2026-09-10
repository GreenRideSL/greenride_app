# Your first Flutter screen: Welcome

The app opens the welcome design supplied in the conversation. Its Get Started
button opens the three onboarding pages. The background photo and logo are recreated assets;
they are not the original source files from the reference.

## 1. Where the screen starts

`main.dart` calls `runApp(const GreenRideApp())`. In `app.dart`, the
`MaterialApp` now has `home: const WelcomeScreen()`. `home` is the initial
screen, roughly like deciding what your `/` route displays in Laravel.

Unlike an automatic splash screen, this welcome screen remains visible. There
is no timed redirect and no network request when it opens.

## 2. Understand the widget layers

The implementation is `lib/views/welcome/welcome_screen.dart`:

```text
WelcomeScreen
  AnnotatedRegion       White Android status/navigation icons over the photo
  Scaffold              Standard Material screen structure
    Stack               Put layers on top of each other
      Image.asset       Bundled cycling photo
      ColoredBox        Darken the photo
      DecoratedBox      Increase darkening near the bottom
      SafeArea          Keep content away from system bars and cutouts
        LayoutBuilder   Read the available size
        Scroll view     Allow access on small screens or with enlarged text
          Welcome card
            ClipRRect        Rounded card corners
            BackdropFilter   Blur the photograph behind this card only
            DecoratedBox     Translucent tint and thin border
            Text             WELCOME
            Circular logo
            Text             The two-line welcome message
          FilledButton       Get Started
```

Think of `Stack` as overlapping elements in CSS, `Padding` as CSS padding, and
`Column` as a vertical flex layout. `BackdropFilter` resembles CSS
`backdrop-filter: blur(...)`. These are real Flutter widgets, not one flattened
screenshot of an interface.

The card and button are sized from the reference's proportions. Their widths
are capped on wider displays; text still respects the user's accessibility
scale. Content can grow and scroll instead of overflowing. The button retains
a minimum 48-logical-pixel touch area.

The device supplies the real status bar, clock, and icons. The mockup's black
phone frame and outer white canvas are not part of the app interface.

## 3. How the colors stay consistent

`lib/core/theme/app_colors.dart` is the palette. The main brand color is
`#0A6B3A`, the welcome heading is pale green, and the logo outline is leaf green.
`app_theme.dart` applies the brand color to standard Material filled buttons.
The welcome screen uses shared photographic overlay tokens in both light and
dark mode to keep the reference's appearance.

Text styles begin with `Theme.of(context).textTheme` and apply the reference's
sizes and spacing. No additional UI, font, or state-management package was added.

## 4. How images are loaded

`pubspec.yaml` registers these assets:

- `assets/images/welcome_background.png`
- `assets/images/greenride_logo.png`

`Image.asset` loads them from the installed app. They work offline and have no
dependency on Laravel. To use exact original artwork later, replace these files
with the originals and restart the app. Generation provenance and exact prompts
are recorded in [welcome-assets.md](welcome-assets.md).

## 5. MVC and the Get Started button

This file is the **View**. There is no data or business operation requiring a
Model or Controller. Keeping MVC clear means placing responsibilities correctly,
not adding an empty controller for every screen.

`WelcomeScreen` accepts an optional `onGetStarted` callback, a function called
when the button is pressed. `app.dart` supplies a callback that pushes the
`/onboarding` route. The welcome page remains below it in the navigation stack,
so going back from the first onboarding page returns here.

Navigation stays in the presentation layer. When we implement login, its
controller will manage validation/loading, and its service will call Laravel.

## 6. Run and check it

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d ANDROID_DEVICE_ID
```

Replace the device ID using the output of `flutter devices`. A full restart is
appropriate after the new asset registration. The previous environment audit
found no Android SDK; Android device verification still requires that setup.

The widget checks cover initial welcome rendering and a connected callback at
320x568 portrait and 852x393 landscape with 200% text scaling. A separate local
Flutter-rendered preview was inspected at 393x852, using Roboto and safe-area
insets. This preview does not simulate real Android system bars.
