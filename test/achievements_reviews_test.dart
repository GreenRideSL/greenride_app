import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/features/achievements/achievements_screen.dart';
import 'package:greenride_app/features/rentals/rental_reviews_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response json(Map<String, dynamic> data, [int status = 200]) =>
    http.Response(jsonEncode(data), status);

void main() {
  setUp(() {
    AppDataStore.instance.clear();
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() => AppDataStore.instance.clear());

  testWidgets(
    'real achievement progress fits compact screens and larger text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const badge = {
        'code': 'distance_10k',
        'title': 'Distance Explorer',
        'description': 'Ride a total of 10 km.',
        'icon_key': 'distance',
        'rule_code': 'distance_m',
        'current': 3000,
        'threshold': 10000,
        'progress': 0.3,
        'unlocked_at': null,
      };
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.5)),
                child: child!,
              ),
              home: const AchievementsScreen(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('77'), findsOneWidget);
          expect(find.text('4 days'), findsOneWidget);
          expect(find.text('3.0 / 10 km'), findsNWidgets(2));
          expect(find.text('Monthly Warrior'), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient(
          (_) async => json({
            'data': {
              'achievements': [badge],
              'next': badge,
              'green_points': 77,
              'streak_days': 4,
            },
          }),
        ),
      );
    },
  );

  testWidgets(
    'review rating is required and a failed save keeps the draft for retry',
    (tester) async {
      var saved = false, fail = true;
      Map<String, dynamic>? review;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(
              home: RentalReviewsScreen(id: 7, name: 'Real Bicycle'),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Write a Review'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save Review'));
          await tester.pumpAndSettle();
          expect(
            find.text('Choose a rating from 1 to 5 stars.'),
            findsOneWidget,
          );
          expect(saved, isFalse);
          await tester.tap(find.byTooltip('4 stars'));
          await tester.enterText(find.byType(TextField), 'Comfortable ride');
          await tester.tap(find.text('Save Review'));
          await tester.pumpAndSettle();
          expect(find.text('Please retry'), findsOneWidget);
          expect(find.text('Comfortable ride'), findsOneWidget);
          fail = false;
          await tester.tap(find.text('Save Review'));
          await tester.pumpAndSettle();
          expect(saved, isTrue);
          expect(find.text('Edit Your Review'), findsOneWidget);
          expect(find.text('Comfortable ride'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.method == 'PUT') {
            expect(jsonDecode(request.body), {
              'rating': 4,
              'comment': 'Comfortable ride',
            });
            if (fail) return json({'message': 'Please retry'}, 500);
            saved = true;
            review = {
              'id': 1,
              'rating': 4,
              'comment': 'Comfortable ride',
              'is_mine': true,
              'reviewer_name': 'Rider',
              'created_at': '2026-10-21T00:00:00Z',
            };
            return json({'success': true});
          }
          return json({
            'data': [?review],
            'can_review': true,
            'my_review': review,
            'summary': {
              'rating_average': review == null ? null : 4,
              'rating_count': review == null ? 0 : 1,
            },
            'meta': {'current_page': 1, 'last_page': 1},
          });
        }),
      );
    },
  );
}
