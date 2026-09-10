import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/app.dart';
import 'package:greenride_app/controllers/onboarding_controller.dart';
import 'package:greenride_app/views/onboarding/onboarding_screen.dart';

void main() {
  Future<void> tapButton(WidgetTester tester, String text) async {
    final button = find.widgetWithText(FilledButton, text);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Welcome links all three pages in order with no Skip action', (
    tester,
  ) async {
    setViewport(tester, const Size(393, 852));
    await tester.pumpWidget(const GreenRideApp());
    await tester.pumpAndSettle();
    await tapButton(tester, 'Get Started');

    expect(find.text('Ride Green. Live Clean.'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tapButton(tester, 'Next');
    expect(find.text('Track Your Rides'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tapButton(tester, 'Next');
    expect(find.text('Make an Impact'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 3 of 3'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Next'), findsNothing);

    final button = find.widgetWithText(FilledButton, 'Get Started');
    expect(tester.getCenter(button).dx, closeTo(393 / 2, 1));

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Track Your Rides'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Ride Green. Live Clean.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('WELCOME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(852, 393)]) {
    testWidgets('Onboarding scrolls and completes at $size with large text', (
      tester,
    ) async {
      setViewport(tester, size);
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: OnboardingScreen(onCompleted: () => completed = true),
        ),
      );
      await tester.pumpAndSettle();
      await tapButton(tester, 'Next');
      expect(find.text('Track Your Rides'), findsOneWidget);
      await tapButton(tester, 'Next');
      expect(find.text('Make an Impact'), findsOneWidget);
      await tapButton(tester, 'Get Started');
      expect(completed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  test('Progression stays inside the available page bounds', () {
    final controller = OnboardingController(pageCount: 3);
    addTearDown(controller.dispose);
    for (var i = 0; i < 10; i++) {
      controller.next();
    }
    expect(controller.currentIndex, 2);
    for (var i = 0; i < 10; i++) {
      controller.previous();
    }
    expect(controller.currentIndex, 0);
  });
}
