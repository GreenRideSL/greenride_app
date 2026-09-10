import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/main.dart' as entrypoint;
import 'package:greenride_app/views/welcome/welcome_screen.dart';

void main() {
  testWidgets('Application opens on the welcome screen', (tester) async {
    final orientationRequests = <dynamic>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientationRequests.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Exercise the actual entry point used by `flutter run`, not just the app
    // widget in isolation.
    await entrypoint.main();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(orientationRequests, [
      ['DeviceOrientation.portraitUp'],
    ]);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('WELCOME'), findsOneWidget);
    expect(find.textContaining('Prepare for your next'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Get Started'), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(852, 393)]) {
    testWidgets('Welcome remains usable at $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var started = false;

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: WelcomeScreen(onGetStarted: () => started = true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));

      expect(started, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
