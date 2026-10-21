import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/app.dart';
import 'package:greenride_app/controllers/session_controller.dart';
import 'package:greenride_app/core/config/app_config.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/models/auth_mode.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:greenride_app/services/greenride_api.dart';
import 'package:greenride_app/views/auth/auth_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _user = {'id': 1, 'name': 'Rider', 'email': 'rider@example.com'};

http.Response _success(http.Request request) => http.Response(
  jsonEncode({
    'success': true,
    'data': request.url.path.endsWith('/auth/me')
        ? {'user': _user}
        : request.url.path.endsWith('/auth/login')
        ? {'user': _user, 'access_token': 'new-token', 'token_type': 'Bearer'}
        : <String, dynamic>{},
  }),
  200,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    AppDataStore.instance.clear();
    FlutterSecureStorage.setMockInitialValues({
      AppConfig.accessTokenStorageKey: 'old-token',
    });
  });
  tearDown(() {
    GreenRideApi.onUnauthorized = null;
    AppDataStore.instance.clear();
  });

  test(
    'concurrent JSON, empty and HTML 401s notify and clear the session',
    () async {
      await http.runWithClient(() async {
        final session = SessionController();
        addTearDown(session.dispose);
        await session.restore();
        expect(session.status, SessionStatus.signedIn);
        var signedOutNotifications = 0;
        session.addListener(() {
          if (session.status == SessionStatus.signedOut) {
            signedOutNotifications++;
          }
        });
        AppDataStore.instance.myShopData = {'id': 1};
        final requests = <Future<void>>[];
        for (final body in [
          '{"message":"Unauthenticated."}',
          '',
          '<html>401</html>',
        ]) {
          final api = GreenRideApi(
            client: MockClient((_) async => http.Response(body, 401)),
          );
          addTearDown(api.close);
          requests.add(
            expectLater(
              api.profile(),
              throwsA(
                isA<ApiException>().having(
                  (error) => error.statusCode,
                  'status',
                  401,
                ),
              ),
            ),
          );
        }
        await Future.wait(requests);
        expect(signedOutNotifications, 1);
        expect(session.user, isNull);
        expect(AppDataStore.instance.myShopData, isNull);
        expect(
          await const FlutterSecureStorage().read(
            key: AppConfig.accessTokenStorageKey,
          ),
          isNull,
        );
      }, () => MockClient((request) async => _success(request)));
    },
  );

  test('a delayed old-token 401 cannot sign out a new session', () async {
    await http.runWithClient(() async {
      final session = SessionController();
      addTearDown(session.dispose);
      await session.restore();
      final response = Completer<http.Response>();
      final started = Completer<void>();
      final api = GreenRideApi(
        client: MockClient((_) {
          started.complete();
          return response.future;
        }),
      );
      addTearDown(api.close);
      final request = expectLater(api.profile(), throwsA(isA<ApiException>()));
      await started.future;
      await session.logout();
      await session.authenticate(AuthMode.signIn, {});
      response.complete(http.Response('{}', 401));
      await request;
      expect(session.status, SessionStatus.signedIn);
      expect(
        await const FlutterSecureStorage().read(
          key: AppConfig.accessTokenStorageKey,
        ),
        'new-token',
      );
    }, () => MockClient((request) async => _success(request)));
  });

  test(
    'session checks coalesce and keep the session on non-401 failures',
    () async {
      var checks = 0;
      var status = 200;
      await http.runWithClient(
        () async {
          final session = SessionController();
          addTearDown(session.dispose);
          await session.restore();
          checks = 0;
          for (final failure in [403, 500, 0]) {
            status = failure;
            await Future.wait([session.validate(), session.validate()]);
            expect(session.status, SessionStatus.signedIn);
          }
          expect(checks, 3);
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/auth/me')) {
            checks++;
            if (status == 0) throw http.ClientException('offline');
            if (status != 200) return http.Response('{}', status);
          }
          return _success(request);
        }),
      );
    },
  );

  for (final trigger in ['refresh', 'navigation', 'resume', 'startup']) {
    testWidgets(
      'expired session redirects to login on $trigger and clears history',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var expired = trigger == 'startup';
        await http.runWithClient(
          () async {
            await tester.pumpWidget(const GreenRideApp());
            await tester.pumpAndSettle();
            if (!expired) {
              expect(find.byType(HomeScreen), findsOneWidget);
              expired = true;
              if (trigger == 'refresh') {
                await expectLater(
                  GreenRideApi().profile(),
                  throwsA(isA<ApiException>()),
                );
              } else if (trigger == 'navigation') {
                Navigator.of(tester.element(find.byType(HomeScreen))).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const Scaffold(body: Text('Protected page')),
                  ),
                );
              } else {
                tester.binding.handleAppLifecycleStateChanged(
                  AppLifecycleState.paused,
                );
                tester.binding.handleAppLifecycleStateChanged(
                  AppLifecycleState.resumed,
                );
              }
              await tester.pumpAndSettle();
            }
            expect(find.byType(AuthScreen), findsOneWidget);
            expect(find.byType(HomeScreen), findsNothing);
            expect(find.text('Protected page'), findsNothing);
            expect(
              Navigator.of(tester.element(find.byType(AuthScreen))).canPop(),
              isFalse,
            );
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          },
          () => MockClient(
            (request) async => expired
                ? http.Response('<html>Unauthenticated</html>', 401)
                : _success(request),
          ),
        );
      },
    );
  }
}
