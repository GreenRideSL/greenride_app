import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/rentals/bike_details_screen.dart';
import 'package:greenride_app/features/rentals/rental_shop_details_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
    'shop fleet shows API categories and refreshes after bicycle details',
    (tester) async {
      AppDataStore.instance.clear();
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() => AppDataStore.instance.clear());
      var stock = 3, loads = 0;
      Map<String, dynamic> bike() => {
        'id': 7,
        'shop_id': 9,
        'name': 'Actual Hybrid',
        'type': 'Hybrid',
        'stock_quantity': stock,
        'is_available': true,
      };

      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: RentalShopDetailsScreen(shopId: 9)),
          );
          await tester.pumpAndSettle();
          expect(find.text('14 Bikes In Stock'), findsOneWidget);
          expect(find.text('Hybrid'), findsOneWidget);
          expect(find.text('All 14'), findsOneWidget);
          await tester.ensureVisible(find.text('View Specs'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('View Specs'));
          await tester.pumpAndSettle();
          expect(find.byType(BikeDetailsScreen), findsOneWidget);
          stock = 6;
          Navigator.of(tester.element(find.byType(BikeDetailsScreen))).pop();
          await tester.pumpAndSettle();
          expect(loads, 2);
          expect(find.text('17 Bikes In Stock'), findsOneWidget);
          expect(find.text('All 17'), findsOneWidget);
          expect(find.text('Hybrid (6)'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/rental-bikes/7')) {
            return http.Response(
              jsonEncode({
                'data': {'bike': bike()},
              }),
              200,
            );
          }
          loads++;
          return http.Response(
            jsonEncode({
              'data': {
                'shop': {
                  'id': 9,
                  'name': 'Real Shop',
                  'fleet_totals': {'Electric': 4, 'Road': 7, 'Hybrid': stock},
                  'bikes': [bike()],
                },
              },
            }),
            200,
          );
        }),
      );
    },
  );
}
