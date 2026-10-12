import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/achievements/achievements_screen.dart';
import 'package:greenride_app/features/emergency/emergency_contacts_screen.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/features/more/more_options_sheet.dart';
import 'package:greenride_app/features/rentals/bike_details_screen.dart';
import 'package:greenride_app/features/rentals/my_reservations_screen.dart';
import 'package:greenride_app/features/rentals/rental_marketplace_bikes_screen.dart';
import 'package:greenride_app/features/rentals/rental_marketplace_shops_screen.dart';
import 'package:greenride_app/features/rentals/rental_shop_details_screen.dart';
import 'package:greenride_app/features/rentals/reservation_screen.dart';

void main() {
  testWidgets('New feature screens fit a compact phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final screens = <(Widget, String)>[
      (const AchievementsScreen(), 'Community Rider'),
      (const RentalMarketplaceBikesScreen(), 'TrailBlazer X'),
      (const RentalMarketplaceShopsScreen(), 'GreenRide Trail & Lake Station'),
      (const RentalShopDetailsScreen(), 'TrailBlazer X'),
      (const BikeDetailsScreen(), 'Availability'),
      (const ReservationScreen(), 'Reservation Summary'),
      (const MyReservationsScreen(), 'Past Reservations'),
      (const EmergencyContactsScreen(), 'In case of an emergency'),
    ];

    for (final screen in screens) {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: screen.$1));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(screen.$2).first);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: screen.$1.runtimeType.toString(),
      );
    }
  });

  testWidgets('More options opens the new feature screens', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final item in const [
      ('Achievements', 'Celebrate your greener milestones.'),
      (
        'Emergency Contacts',
        'Quick access to important emergency services in Sri Lanka',
      ),
      ('Reservations', 'Manage your bike reservations'),
      ('Bike Rentals', 'EcoCruiser V2'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const HomeScreen()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('More').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(MoreOptionsSheet),
          matching: find.text(item.$1),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(item.$2).first, findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Rental flow reaches reservation list', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: RentalMarketplaceBikesScreen()),
    );
    await tester.tap(find.text('Rental Shops'));
    await tester.pumpAndSettle();
    expect(find.byType(RentalMarketplaceShopsScreen), findsOneWidget);

    await tester.ensureVisible(find.text('View Fleet').first);
    await tester.tap(find.text('View Fleet').first);
    await tester.pumpAndSettle();
    expect(find.byType(RentalShopDetailsScreen), findsOneWidget);

    await tester.ensureVisible(find.text('View Specs').first);
    await tester.tap(find.text('View Specs').first);
    await tester.pumpAndSettle();
    expect(find.byType(BikeDetailsScreen), findsOneWidget);

    await tester.tap(find.text('Reserve Now'));
    await tester.pumpAndSettle();
    expect(find.byType(ReservationScreen), findsOneWidget);

    await tester.tap(find.text('Send Reservation Request'));
    await tester.pumpAndSettle();
    expect(find.byType(MyReservationsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
