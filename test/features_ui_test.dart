import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/navigation/app_routes.dart';
import 'package:greenride_app/features/goals/goals_screen.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/features/profile/personalization_screen.dart';
import 'package:greenride_app/features/profile/profile_screen.dart';
import 'package:greenride_app/features/rides/active_ride_tracking_screen.dart';
import 'package:greenride_app/features/rides/ready_to_ride_screen.dart';
import 'package:greenride_app/features/rides/ride_history_screen.dart';
import 'package:greenride_app/features/rides/start_ride_screen.dart';
import 'package:greenride_app/features/rides/trip_summary_screen.dart';

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> show(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: screen));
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
    expect(find.text('Ready to Ride'), findsOneWidget);
    expect(find.text('Nature Tour'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ride history category chips filter the visible rides', (
    tester,
  ) async {
    viewport(tester, const Size(390, 844));
    await show(tester, const RideHistoryScreen());

    await tester.tap(find.text('Leisure').first);
    await tester.pump();
    expect(find.text('Lake Loop'), findsOneWidget);
    expect(find.text('Downtown Commute'), findsNothing);
    expect(find.text('Evening Fitness'), findsNothing);

    await tester.ensureVisible(find.text('Tourism'));
    await tester.tap(find.text('Tourism'));
    await tester.pump();
    expect(find.text('No Tourism rides yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Goals add action opens the set new goal form', (tester) async {
    viewport(tester, const Size(390, 844));
    await show(tester, const GoalsScreen());

    await tester.tap(find.byTooltip('Set new goal'));
    await tester.pumpAndSettle();
    expect(find.text('Choose what you want to achieve'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ready screen starts active tracking and summary grid fits', (
    tester,
  ) async {
    viewport(tester, const Size(320, 568));
    await tester.pumpWidget(
      MaterialApp(
        home: const ReadyToRideScreen(),
        routes: {
          AppRoutes.activeRideTracking: (_) => const ActiveRideTrackingScreen(),
        },
      ),
    );
    await tester.ensureVisible(find.text('Start Tracking'));
    await tester.tap(find.text('Start Tracking'));
    await tester.pumpAndSettle();
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await show(tester, const TripSummaryScreen());
    expect(find.text('Distance'), findsOneWidget);
    expect(find.text('CO₂ Saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
