# Onboarding: the first working MVC flow

The main welcome is the signed-out launch screen, including in Chrome. Its Get Started
button opens these pages in order:

1. GreenRide wordmark, "Ride Green. Live Clean.", and the cycling photograph.
2. "Track Your Rides" and its GPS tracking illustration.
3. "Make an Impact" and its sustainability illustration.

There are no Skip controls. Next buttons and the final Get Started button are
centered horizontally. The last button retains the reference's label.

## 1. The Model stores the content

Open `lib/models/onboarding_page.dart`. Each `OnboardingPage` is a Dart object
with a kind, an image path, a title, and an optional description. The ordered
`pages` list holds the three designs.

This is similar to preparing an array of content for a Blade view. It needs no
database or Laravel endpoint because these pages contain static introductory
information. The statistics in the tracking artwork are illustrative, not data
from the user's account.

## 2. The Controller manages progression

Open `lib/controllers/onboarding_controller.dart`. The controller starts at
index 0 (Dart lists count from zero). `next()` increments the index, and
`previous()` decrements it. Both guard the first/last boundary.

`notifyListeners()` tells the listening view that state has changed. There is
no HTTP request, widget creation, or navigation inside this controller.

## 3. The View renders the selected model

Open `lib/views/onboarding/onboarding_screen.dart`. `ListenableBuilder` listens
to the controller and rebuilds the content and progress dots when the index
changes. The first page has a wordmark and full-width photo; the two feature
pages have centered artwork, a heading, and supporting text.

The view creates and disposes its controller. Disposing it when the route closes
releases the notification resources. This is a mobile lifecycle detail you
usually do not manage inside a short-lived Laravel request.

The back arrow calls `previous()` until the first page. On the first page it
uses Flutter's Navigator to return to the main welcome. `PopScope` makes Android
system back follow that same page order. There are no fake status-bar clocks or
home indicators; Android supplies its own system UI.

## 4. How Get Started opens the flow

`lib/app.dart` registers `/onboarding` in `MaterialApp.routes`. It passes this
action into the welcome view:

```dart
Navigator.of(context).pushNamed(OnboardingScreen.routeName);
```

This is a mobile navigation route, not a Laravel API route. It changes the
visible screen without calling the server.

The final Get Started button opens Sign In, whose Register tab opens the
registration form. Startup checks for a saved session: authenticated users
open the temporary session screen directly; signed-out users begin at Welcome.
See [authentication.md](authentication.md).

The app does not store an "onboarding completed" preference. Logout returns to
Sign In directly; a fresh signed-out launch starts the introduction again.

## 5. Styling and assets

Colors remain centralized in `lib/core/theme/app_colors.dart`. Onboarding uses
the reference's white background, dark headings, muted descriptions, green
active dots, and rounded green Material buttons in either device theme.

The layout caps its width on desktop. Small screens and enlarged text can scroll
to the bottom actions. Buttons preserve a 48-logical-pixel minimum touch target
even where the reference looks smaller.

The generated illustrations and wordmark are stored in `assets/images/` and
registered in `pubspec.yaml`; they load without the API. They are recreations of
the reference, not the original source artwork. See the exact paths, generation
method, and prompts in [onboarding-assets.md](onboarding-assets.md).

## 6. Run the updated app in Chrome

Stop the old Flutter run with `q`, then run from the project root:

```powershell
flutter pub get
flutter run -d chrome --target lib/main.dart
```

Use the newly opened Chrome window. A full restart includes the new images and
starts from the main welcome; hot reload can preserve the current route/page.
VS Code also has an explicit **GreenRide - Chrome** launch configuration.

## 7. Verification

`flutter analyze` and `flutter test` validate the app. The tests exercise the
real `main()` entry point, ordered navigation, progress dots, absence of Skip,
button centering, back arrows/system back, controller bounds, and a supplied
completion callback at 200% text scale in small portrait and landscape sizes.

The whole flow was also launched in an isolated Chrome browser and clicked
through in order at 393x852. Screenshots were inspected and no browser runtime
exceptions or failed asset requests were recorded. Android compilation/device
checks remain pending the Android SDK setup.
