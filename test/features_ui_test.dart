import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/features/profile/personalization_screen.dart';
import 'package:greenride_app/features/profile/profile_screen.dart';
import 'package:greenride_app/features/rides/start_ride_screen.dart';

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> show(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pumpAndSettle();
  }

  testWidgets('Home and More options render on a compact phone', (
    tester,
  ) async {
    viewport(tester, const Size(320, 568));
    await show(tester, const HomeScreen());

    expect(find.text('Welcome back,\nAlex!'), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('More Options'), findsOneWidget);
    expect(find.text('Emergency Contacts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Profile and personalization remain scrollable on a compact phone',
    (tester) async {
      viewport(tester, const Size(320, 568));
      await show(tester, const ProfileScreen());
      await tester.ensureVisible(find.text('Logout'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await show(tester, const PersonalizationScreen());
      await tester.ensureVisible(find.text('Save Profile'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Ride purpose selection and next flow work on a compact phone', (
    tester,
  ) async {
    viewport(tester, const Size(320, 568));
    await show(tester, const StartRideScreen());
    await tester.ensureVisible(find.text('Nature Tour'));
    await tester.tap(find.text('Nature Tour'));
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Nature Tour selected'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
