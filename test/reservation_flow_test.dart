import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/config/app_config.dart';
import 'package:greenride_app/features/rentals/my_reservations_screen.dart';
import 'package:greenride_app/features/rentals/rental_data.dart';
import 'package:greenride_app/features/rentals/reservation_management_screen.dart';
import 'package:greenride_app/features/rentals/reservation_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _bike = {
  'id': 7,
  'shop_id': 9,
  'name': 'Actual Rental Bicycle',
  'type': 'Road',
  'hourly_rate_minor': 12345,
  'currency': 'LKR',
};
const _shop = {
  'id': 9,
  'name': 'Actual Rental Shop',
  'address': 'Real pickup address',
  'phone': '+94771234567',
};
const _pricing = {
  'currency': 'LKR',
  'hourly_rate_minor': 12345,
  'billable_hours': 3,
  'subtotal_minor': 37035,
  'service_fee_minor': 0,
  'total_minor': 37035,
};
Map<String, dynamic> _reservation({
  String status = 'pending',
  List<String> actions = const [],
}) => {
  'id': 11,
  'bike_id': 7,
  'bike': _bike,
  'shop': _shop,
  'pricing': _pricing,
  'rider': {
    'name': 'Actual Rider',
    'email': 'rider@example.com',
    'phone': '+94771234567',
  },
  'status': status,
  'payment_status': status == 'active' || status == 'completed'
      ? 'paid'
      : 'unpaid',
  'starts_at': DateTime.now()
      .toUtc()
      .add(const Duration(days: 1))
      .toIso8601String(),
  'ends_at': DateTime.now()
      .toUtc()
      .add(const Duration(days: 1, hours: 3))
      .toIso8601String(),
  'can_cancel': status == 'pending' || status == 'confirmed',
  'available_actions': actions,
};
http.Response _json(Map<String, dynamic> value, [int status = 200]) =>
    http.Response(jsonEncode(value), status);

void main() {
  setUp(() {
    AppDataStore.instance.clear();
    FlutterSecureStorage.setMockInitialValues({
      AppConfig.accessTokenStorageKey: 'token',
    });
    AppDataStore.instance.profileData = {
      'id': 1,
      'name': 'Actual Rider',
      'email': 'rider@example.com',
      'phone': '+94771234567',
    };
  });
  tearDown(() => AppDataStore.instance.clear());

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  testWidgets('rider phone cannot be saved empty or invalid', (tester) async {
    AppDataStore.instance.profileData = {
      'name': 'Actual Rider',
      'email': 'rider@example.com',
    };
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(home: ReservationScreen(bike: RentalBike.fromApi(_bike))),
        );
        await tester.pumpAndSettle();
        expect(find.text('Required'), findsOneWidget);
        await tap(tester, find.text('Edit'));
        await tap(tester, find.widgetWithText(FilledButton, 'Save'));
        expect(find.text('Phone number is required.'), findsOneWidget);
        final phone = find.widgetWithText(TextFormField, 'Phone *');
        await tester.enterText(phone, 'invalid');
        await tap(tester, find.widgetWithText(FilledButton, 'Save'));
        expect(
          find.text('Use country code, e.g. +94771234567.'),
          findsOneWidget,
        );
        await tester.enterText(phone, '+94 77 123 4567');
        await tap(tester, find.widgetWithText(FilledButton, 'Save'));
        expect(find.text('Edit rider details'), findsNothing);
        expect(find.text('+94771234567'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient(
        (_) async => _json({
          'data': {'shop': _shop},
        }),
      ),
    );
  });

  testWidgets(
    'booking uses real pickup, quote totals and an identical retry payload',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final submissions = <String>[];
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              home: ReservationScreen(bike: RentalBike.fromApi(_bike)),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Actual Rental Shop'), findsWidgets);
          expect(find.text('+94771234567'), findsWidgets);
          expect(find.text('Kasun Perera'), findsNothing);
          await tap(tester, find.text('Check Price & Availability'));
          expect(find.text('LKR 370.35'), findsNWidgets(2));
          expect(find.text('LKR 0.00'), findsOneWidget);
          await tap(tester, find.text('Send Reservation Request'));
          expect(find.byType(ReservationScreen), findsOneWidget);
          await tap(tester, find.text('Send Reservation Request'));
          expect(submissions, hasLength(2));
          expect(submissions[0], submissions[1]);
          expect(find.byType(MyReservationsScreen), findsOneWidget);
          expect(find.text('Pending'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer token');
          if (request.url.path.endsWith('/rental-shops/9')) {
            return _json({
              'data': {'shop': _shop},
            });
          }
          if (request.url.path.endsWith('/rental-quotes')) {
            return _json({
              'data': {
                'quote': {'id': 22, ..._pricing},
              },
            }, 201);
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/reservations')) {
            submissions.add(request.body);
            final body = jsonDecode(request.body);
            expect(body['quote_id'], 22);
            expect(body['rider']['phone'], '+94771234567');
            if (submissions.length == 1) {
              throw http.ClientException('response lost');
            }
            return _json({
              'data': {'reservation': _reservation()},
            }, 201);
          }
          return _json({
            'data': request.url.queryParameters['tab'] == 'upcoming'
                ? [_reservation()]
                : [],
            'meta': {
              'counts': {'upcoming': 1, 'past': 0, 'cancelled': 0},
              'last_page': 1,
            },
          });
        }),
      );
    },
  );

  testWidgets(
    'cancellation refreshes real tabs and details cannot create another booking',
    (tester) async {
      var cancelled = false;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: MyReservationsScreen()),
          );
          await tester.pumpAndSettle();
          await tap(tester, find.text('View Details'));
          expect(find.text('Send Reservation Request'), findsNothing);
          expect(find.textContaining('#11'), findsWidgets);
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tap(tester, find.text('Cancel'));
          await tap(
            tester,
            find.widgetWithText(FilledButton, 'Cancel reservation'),
          );
          expect(cancelled, isTrue);
          expect(find.text('Actual Rental Bicycle'), findsNothing);
          await tap(tester, find.text('Cancelled (1)'));
          expect(find.text('Actual Rental Bicycle'), findsOneWidget);
          expect(find.text('Cancelled'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/11/cancel')) {
            cancelled = true;
            return _json({
              'data': {'reservation': _reservation(status: 'cancelled')},
            });
          }
          if (request.url.path.endsWith('/11')) {
            return _json({
              'data': {'reservation': _reservation()},
            });
          }
          final tab = request.url.queryParameters['tab'];
          return _json({
            'data': tab == (cancelled ? 'cancelled' : 'upcoming')
                ? [_reservation(status: cancelled ? 'cancelled' : 'pending')]
                : [],
            'meta': {
              'counts': {
                'upcoming': cancelled ? 0 : 1,
                'past': 0,
                'cancelled': cancelled ? 1 : 0,
              },
              'last_page': 1,
            },
          });
        }),
      );
    },
  );

  testWidgets(
    'provider actions confirm, record payment and complete using existing cards',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var status = 'pending';
      final actions = <String>[];
      Map<String, dynamic> record() => _reservation(
        status: status,
        actions: status == 'confirmed'
            ? ['collect']
            : status == 'active'
            ? ['complete']
            : ['confirm', 'reject'],
      );
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: ReservationManagementScreen()),
          );
          await tester.pumpAndSettle();
          await tap(tester, find.widgetWithText(OutlinedButton, '✓ Confirm'));
          await tap(
            tester,
            find.widgetWithText(FilledButton, 'Confirm reservation'),
          );
          await tap(tester, find.text('Confirmed (1)'));
          await tap(tester, find.text('Actual Rental Bicycle'));
          await tap(
            tester,
            find.widgetWithText(TextButton, 'Record payment & handover'),
          );
          expect(find.textContaining('LKR 370.35'), findsWidgets);
          await tap(
            tester,
            find.widgetWithText(FilledButton, 'Record payment & handover'),
          );
          expect(find.text('Collected'), findsOneWidget);
          await tap(tester, find.text('Actual Rental Bicycle'));
          await tap(
            tester,
            find.widgetWithText(TextButton, 'Mark returned & complete'),
          );
          await tap(
            tester,
            find.widgetWithText(FilledButton, 'Mark returned & complete'),
          );
          await tap(tester, find.text('Completed (1)'));
          expect(find.text('Actual Rental Bicycle'), findsOneWidget);
          expect(find.text('Completed'), findsOneWidget);
          expect(actions, ['confirm', 'collect', 'complete']);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/action')) {
            final action = jsonDecode(request.body)['action'] as String;
            actions.add(action);
            status = {
              'confirm': 'confirmed',
              'collect': 'active',
              'complete': 'completed',
            }[action]!;
            return _json({
              'data': {'reservation': record()},
            });
          }
          if (request.url.path.endsWith('/11')) {
            return _json({
              'data': {'reservation': record()},
            });
          }
          final tab = request.url.queryParameters['tab'];
          final selected = status == 'active' ? 'confirmed' : status;
          return _json({
            'data': tab == selected ? [record()] : [],
            'meta': {
              'last_page': 1,
              'counts': {
                'pending': status == 'pending' ? 1 : 0,
                'confirmed': selected == 'confirmed' ? 1 : 0,
                'completed': status == 'completed' ? 1 : 0,
              },
            },
          });
        }),
      );
    },
  );

  testWidgets(
    'rescheduling requotes the new duration and returns for provider confirmation',
    (tester) async {
      var rescheduled = false;
      final record = _reservation(status: 'confirmed');
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReservationScreen(
                          bike: RentalBike.fromApi(_bike),
                          reservationId: 11,
                          reschedule: true,
                        ),
                      ),
                    ),
                    child: const Text('Open reschedule'),
                  ),
                ),
              ),
            ),
          );
          await tap(tester, find.text('Open reschedule'));
          await tap(tester, find.text('3 hours'));
          await tap(tester, find.text('2 hours'));
          await tap(tester, find.text('Check Price & Availability'));
          expect(find.text('LKR 40.00'), findsNWidgets(2));
          expect(
            find.text('Rescheduling requires provider confirmation again.'),
            findsOneWidget,
          );
          await tap(tester, find.text('Request Reschedule'));
          expect(rescheduled, isTrue);
          expect(find.text('Open reschedule'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/reschedule-quote')) {
            final body = jsonDecode(request.body);
            expect(
              DateTime.parse(body['ends_at'])
                  .difference(DateTime.parse(body['starts_at']))
                  .inHours,
              2,
            );
            return _json({
              'data': {
                'quote': {
                  'id': 33,
                  ..._pricing,
                  'hourly_rate_minor': 2000,
                  'subtotal_minor': 4000,
                  'total_minor': 4000,
                },
              },
            }, 201);
          }
          if (request.url.path.endsWith('/reschedule')) {
            expect(jsonDecode(request.body)['quote_id'], 33);
            rescheduled = true;
            return _json({
              'data': {
                'reservation': {...record, 'status': 'pending'},
              },
            });
          }
          return _json({
            'data': {'reservation': record},
          });
        }),
      );
    },
  );

  testWidgets('reservation components fit compact screens with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await http.runWithClient(
      () async {
        for (final screen in [
          ReservationScreen(bike: RentalBike.fromApi(_bike)),
          const MyReservationsScreen(),
          const ReservationManagementScreen(),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.5)),
                child: child!,
              ),
              home: screen,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: screen.runtimeType.toString(),
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        if (request.url.path.endsWith('/rental-shops/9')) {
          return _json({
            'data': {'shop': _shop},
          });
        }
        final tab = request.url.queryParameters['tab'];
        return _json({
          'data': tab == 'pending' || tab == 'upcoming' ? [_reservation()] : [],
          'meta': {'last_page': 1},
        });
      }),
    );
  });

  testWidgets('empty and failed responses never show demo reservations', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: MyReservationsScreen()));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Cancelled (0)'));
      expect(find.text('EcoCruiser V2'), findsNothing);
      expect(find.text('AeroSprint Pro'), findsNothing);
      expect(find.text('Unable to load reservations.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((_) async => _json({}, 500)));
  });
}
