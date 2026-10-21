import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/config/app_config.dart';
import 'package:greenride_app/core/widgets/ride_history_card.dart';
import 'package:greenride_app/features/rentals/catalog_form_support.dart';
import 'package:greenride_app/features/rides/ride_history_screen.dart';
import 'package:greenride_app/features/shops/my_shop_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:greenride_app/services/greenride_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TrackedClient extends MockClient {
  _TrackedClient(super.handler);

  bool closed = false;

  @override
  void close() {
    closed = true;
    super.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppDataStore.instance.clear();
    FlutterSecureStorage.setMockInitialValues({
      AppConfig.accessTokenStorageKey: 'test-token',
    });
  });
  tearDown(() => AppDataStore.instance.clear());

  for (final succeeds in [true, false]) {
    testWidgets(
      'shop management menu unpublishes only on success ($succeeds)',
      (tester) async {
        final shop = <String, dynamic>{
          'id': 1,
          'name': 'Managed hub',
          'is_published': true,
          'bikes': [],
          'fleet_totals': <String, int>{},
        };
        AppDataStore.instance.myShopData = shop;
        var writes = 0;
        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              MaterialApp(theme: ThemeData.dark(), home: const MyShopScreen()),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('Manage shop'));
            await tester.pumpAndSettle();
            expect(find.text('Delete Shop'), findsOneWidget);
            await tester.tap(find.byTooltip('Close'));
            await tester.pumpAndSettle();
            expect(writes, 0);
            expect(find.text('Delete Shop'), findsNothing);
            await tester.tap(find.byTooltip('Manage shop'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Unpublish Shop'));
            await tester.pumpAndSettle();
            expect(writes, 1);
            expect(
              AppDataStore.instance.myShopData?['is_published'],
              !succeeds,
            );
            await tester.tap(find.byTooltip('Manage shop'));
            await tester.pumpAndSettle();
            expect(
              find.text(succeeds ? 'Publish Shop' : 'Unpublish Shop'),
              findsWidgets,
            );
            await tester.pumpWidget(const SizedBox.shrink());
          },
          () => MockClient((request) async {
            if (request.method == 'POST') {
              expect(request.url.path, '/api/v1/rental-shops/1/unpublish');
              writes++;
              return http.Response(
                jsonEncode({
                  'data': {
                    'shop': {...shop, 'is_published': false},
                  },
                }),
                succeeds ? 200 : 422,
              );
            }
            return http.Response(
              jsonEncode({
                'data': {'shop': shop},
              }),
              200,
            );
          }),
        );
      },
    );
  }

  for (final (wholeShop, succeeds) in [
    (true, true),
    (true, false),
    (false, true),
  ]) {
    testWidgets(
      'shop management confirms deletion (wholeShop=$wholeShop, succeeds=$succeeds)',
      (tester) async {
        var deleted = false;
        var writes = 0;
        final deletion = Completer<http.Response>();
        Map<String, dynamic> shop() => {
          'id': 1,
          'name': 'Managed hub',
          'is_published': true,
          'fleet_totals': <String, int>{},
          'bikes': [
            if (!deleted)
              {'id': 2, 'name': 'Managed bicycle', 'stock_quantity': 1},
          ],
        };
        AppDataStore.instance.myShopData = shop();
        await http.runWithClient(
          () async {
            await tester.pumpWidget(const MaterialApp(home: MyShopScreen()));
            await tester.pumpAndSettle();
            Future<void> openDelete() async {
              if (wholeShop) {
                await tester.tap(find.byTooltip('Manage shop'));
                await tester.pumpAndSettle();
                await tester.tap(find.text('Delete Shop'));
              } else {
                final button = find.byTooltip('Delete Managed bicycle');
                await tester.ensureVisible(button);
                await tester.pumpAndSettle();
                await tester.tap(button);
              }
              await tester.pumpAndSettle();
            }

            await openDelete();
            await tester.tap(find.text('Cancel'));
            await tester.pumpAndSettle();
            expect(writes, 0);
            await openDelete();
            await tester.tap(find.widgetWithText(TextButton, 'Delete'));
            await tester.pump();
            expect(writes, 1);
            expect(
              tester
                  .widget<PopupMenuButton<String>>(
                    find.byType(PopupMenuButton<String>),
                  )
                  .enabled,
              isFalse,
            );
            deleted = succeeds;
            deletion.complete(
              http.Response(
                succeeds ? '{}' : '{"message":"Deletion rejected"}',
                succeeds ? 200 : 422,
              ),
            );
            await tester.pumpAndSettle();
            if (wholeShop && succeeds) {
              expect(find.text('No shop created yet'), findsOneWidget);
              expect(AppDataStore.instance.myShopData, isNull);
            } else if (succeeds) {
              expect(find.text('Managed bicycle'), findsNothing);
              expect(find.text('Managed hub'), findsWidgets);
            } else {
              expect(find.text('Deletion rejected'), findsOneWidget);
              expect(find.text('Managed bicycle'), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          },
          () => MockClient((request) async {
            if (request.method == 'DELETE') {
              expect(
                request.url.path,
                wholeShop ? '/api/v1/rental-shops/1' : '/api/v1/rental-bikes/2',
              );
              writes++;
              return deletion.future;
            }
            return http.Response(
              jsonEncode({
                'data': {'shop': shop()},
              }),
              200,
            );
          }),
        );
      },
    );
  }

  for (final succeeds in [true, false]) {
    testWidgets(
      'draft publishing updates the shop only on success ($succeeds)',
      (tester) async {
        final shop = <String, dynamic>{
          'id': 1,
          'name': 'Draft hub',
          'is_published': false,
          'bikes': [],
          'fleet_totals': <String, int>{},
        };
        AppDataStore.instance.myShopData = shop;
        final publish = Completer<http.Response>();
        final refresh = Completer<http.Response>();
        var writes = 0;
        await http.runWithClient(
          () async {
            await tester.pumpWidget(const MaterialApp(home: MyShopScreen()));
            await tester.pumpAndSettle();
            final button = find.widgetWithText(FilledButton, 'Publish Shop');
            await tester.ensureVisible(button);
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(writes, 1);
            expect(
              tester
                  .widget<FilledButton>(
                    find.widgetWithText(FilledButton, 'Publishing…'),
                  )
                  .onPressed,
              isNull,
            );
            publish.complete(
              http.Response(
                jsonEncode({
                  'data': {
                    'shop': {...shop, 'is_published': true},
                  },
                }),
                succeeds ? 200 : 422,
              ),
            );
            await tester.pumpAndSettle();
            expect(AppDataStore.instance.myShopData?['is_published'], succeeds);
            // A refresh started before publishing must not restore the draft.
            refresh.complete(
              http.Response(
                jsonEncode({
                  'data': {'shop': shop},
                }),
                200,
              ),
            );
            await tester.pumpAndSettle();
            expect(AppDataStore.instance.myShopData?['is_published'], succeeds);
            expect(
              find.text('Publish Shop'),
              succeeds ? findsNothing : findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          },
          () => MockClient((request) async {
            if (request.url.path.endsWith('/publish')) {
              expect(request.method, 'POST');
              writes++;
              return publish.future;
            }
            return refresh.future;
          }),
        );
      },
    );
  }

  test(
    'screens reuse a connection, reread auth, and reset at session end',
    () async {
      final clients = <_TrackedClient>[];
      final tokens = <String?>[];
      await http.runWithClient(
        () async {
          final first = GreenRideApi();
          await first.myShop();
          first.close();
          expect(clients.single.closed, isFalse);

          await const FlutterSecureStorage().write(
            key: AppConfig.accessTokenStorageKey,
            value: 'updated-token',
          );
          final second = GreenRideApi();
          await second.rentalShops();
          expect(clients, hasLength(1));
          expect(tokens, ['Bearer test-token', 'Bearer updated-token']);

          AppDataStore.instance.clear();
          expect(clients.first.closed, isTrue);
          await second.rentalBikes();
          expect(clients, hasLength(2));
        },
        () {
          final client = _TrackedClient((request) async {
            tokens.add(request.headers['Authorization']);
            return http.Response('{}', 200);
          });
          clients.add(client);
          return client;
        },
      );
    },
  );

  for (final failure in ['connection', '502', '503', '504']) {
    test('GET recovers from a transient $failure failure', () async {
      var attempts = 0;
      final api = GreenRideApi(
        client: MockClient((request) async {
          attempts++;
          expect(request.headers['Authorization'], 'Bearer test-token');
          if (attempts == 1) {
            if (failure == 'connection') {
              throw http.ClientException('disconnected');
            }
            return http.Response('{}', int.parse(failure));
          }
          return http.Response('{"data": []}', 200);
        }),
      );
      addTearDown(api.close);

      expect((await api.rentalShops())['data'], isEmpty);
      expect(attempts, 2);
    });
  }

  test(
    'retries are bounded and exclude writes, rate limits and Retry-After',
    () async {
      for (final scenario in [
        ('GET', 503, <String, String>{}, 2),
        ('POST', 503, <String, String>{}, 1),
        ('GET', 429, <String, String>{}, 1),
        ('GET', 403, <String, String>{}, 1),
        ('GET', 503, {'retry-after': '30'}, 1),
      ]) {
        var attempts = 0;
        final api = GreenRideApi(
          client: MockClient((_) async {
            attempts++;
            return http.Response('{}', scenario.$2, headers: scenario.$3);
          }),
        );
        addTearDown(api.close);

        await expectLater(
          api.request(scenario.$1, '/example'),
          throwsA(isA<ApiException>()),
        );
        expect(attempts, scenario.$4);
      }
    },
  );

  test('startup fetches only profile and dashboard', () async {
    final paths = <String>[];
    await http.runWithClient(
      () => AppDataStore.instance.preload(),
      () => MockClient((request) async {
        paths.add(request.url.path);
        return http.Response('{"data": {}}', 200);
      }),
    );
    expect(paths, unorderedEquals(['/api/v1/profile', '/api/v1/dashboard']));
  });

  testWidgets('My Shop shows cached data during a slow or failed refresh', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    AppDataStore.instance.myShopData = {
      'id': 1,
      'name': 'Cached hub',
      'bikes': [],
      'fleet_totals': <String, int>{},
    };
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: MyShopScreen()));
      await tester.pump();
      expect(find.text('Cached hub'), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      response.complete(http.Response('{}', 500));
      await tester.pumpAndSettle();
      expect(find.text('Cached hub'), findsWidgets);
      expect(find.text('Unable to load shop'), findsNothing);

      invalidateRentalCatalog();
      expect(AppDataStore.instance.myShopData, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((_) => response.future));
  });

  testWidgets('Replaced Trips filter requests only replacement rides', (tester) async {
    final purposes = <String?>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: RideHistoryScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replaced Trips'));
      await tester.pumpAndSettle();
      expect(purposes, [null, 'replaced_trip']);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(purposes.last, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((request) async {
      purposes.add(request.url.queryParameters['purpose']);
      return http.Response('{"data": []}', 200);
    }));
  });

  testWidgets('ride cards render while route enrichment is still loading', (
    tester,
  ) async {
    final route = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: RideHistoryScreen()));
        await tester.pump();
        await tester.pump();
        expect(find.byType(RideHistoryCard), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        route.complete(http.Response('{"data": {"features": []}}', 200));
        await tester.pumpAndSettle();
        expect(find.byType(RideHistoryCard), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        if (request.url.path.endsWith('/route')) return route.future;
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'purpose': 'commute', 'distance_m': 1000},
            ],
          }),
          200,
        );
      }),
    );
  });
}
