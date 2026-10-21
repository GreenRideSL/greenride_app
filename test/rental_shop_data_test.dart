import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/rentals/rental_data.dart';
import 'package:greenride_app/features/rentals/reservation_screen.dart';
import 'package:greenride_app/features/rentals/rental_widgets.dart';

void main() {
  testWidgets('rental prices and totals use LKR and preserve cents', (
    tester,
  ) async {
    final bike = RentalBike.fromApi({'hourly_rate_minor': 12345});
    expect(bike.priceLabel, 'LKR 123.45');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const RentalPrice(price: 12),
                ReservationSummaryCard(
                  bike: bike,
                  duration: 3,
                  pricing: const {
                    'currency': 'LKR',
                    'subtotal_minor': 37035,
                    'service_fee_minor': 200,
                    'total_minor': 37235,
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('LKR 12.00/hr', findRichText: true), findsWidgets);
    expect(find.text('LKR 370.35'), findsOneWidget);
    expect(find.text('LKR 2.00'), findsOneWidget);
    expect(find.text('LKR 372.35'), findsOneWidget);
    expect(find.textContaining(r'$', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
  });
  test('a new shop supports empty and legacy fleet responses', () {
    for (final payload in [
      '{"fleet_totals": []}',
      '{"fleet_totals": {}}',
      '{}',
    ]) {
      final shop = RentalShop.fromApi(jsonDecode(payload));

      expect(shop.fleetTotals, isEmpty);
      expect(shop.fleetCount, 0);
    }
  });

  test('shop fleet totals preserve category stock counts', () {
    final shop = RentalShop.fromApi(
      jsonDecode('{"fleet_totals": {"Electric": 3, "Road": 2}}'),
    );

    expect(shop.fleetTotals, {'Electric': 3, 'Road': 2});
    expect(shop.fleetCount, 5);
  });
}
