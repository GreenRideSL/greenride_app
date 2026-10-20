import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/app.dart';
import 'package:greenride_app/core/config/app_config.dart';
import 'package:greenride_app/features/home/home_screen.dart';
import 'package:greenride_app/features/profile/profile_screen.dart';
import 'package:greenride_app/features/rentals/rental_widgets.dart';
import 'package:greenride_app/core/widgets/profile_avatar.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:greenride_app/views/auth/auth_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _user = {
  'id': 12,
  'name': 'Alice Rider',
  'email': 'alice@example.com',
  'role': 'rider',
};

void main() {
  for (final status in [200, 401, 503]) {
    testWidgets('Nested profile logout handles HTTP $status', (tester) async {
      tester.view.physicalSize = const Size(600, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      FlutterSecureStorage.setMockInitialValues({
        AppConfig.accessTokenStorageKey: '12|test-token',
      });
      var logoutRequests = 0;
      final response = Completer<http.Response>();

      await http.runWithClient(
        () async {
          AppDataStore.instance.clear();
          await tester.pumpWidget(const GreenRideApp());
          await tester.pumpAndSettle();
          expect(find.byType(HomeScreen), findsOneWidget);

          // This shared header opens ProfileScreen without an onLogout callback.
          Navigator.of(tester.element(find.byType(HomeScreen))).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  const Scaffold(body: SafeArea(child: RentalBrandHeader())),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byType(ProfileAvatar));
          await tester.pumpAndSettle();
          expect(
            tester.widget<ProfileScreen>(find.byType(ProfileScreen)).onLogout,
            isNull,
          );

          final logout = find.widgetWithText(FilledButton, 'Logout');
          await tester.ensureVisible(logout);
          await tester.tap(logout);
          await tester.pumpAndSettle();
          expect(logoutRequests, 1);
          expect(tester.widget<FilledButton>(logout).onPressed, isNull);
          response.complete(
            http.Response(jsonEncode({'success': status == 200}), status),
          );
          await tester.pumpAndSettle();

          final token = await const FlutterSecureStorage().read(
            key: AppConfig.accessTokenStorageKey,
          );
          if (status == 503) {
            expect(token, '12|test-token');
            expect(find.byType(ProfileScreen), findsOneWidget);
            expect(
              find.text(
                'The service is temporarily unavailable. Please try again later.',
              ),
              findsOneWidget,
            );
            expect(tester.widget<FilledButton>(logout).onPressed, isNotNull);
          } else {
            expect(token, isNull);
            expect(AppDataStore.instance.profileData, isNull);
            expect(AppDataStore.instance.dashboardData, isNull);
            expect(find.byType(AuthScreen), findsOneWidget);
            expect(find.byType(ProfileScreen), findsNothing);
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            expect(find.byType(AuthScreen), findsOneWidget);
            expect(find.byType(HomeScreen), findsNothing);
          }
          expect(find.text('Logout is coming soon.'), findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          AppDataStore.instance.clear();
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/auth/logout')) {
            expect(request.method, 'POST');
            expect(request.headers['Authorization'], 'Bearer 12|test-token');
            logoutRequests++;
            return response.future;
          }
          final Object data;
          if (request.url.path.endsWith('/auth/me')) {
            data = {'user': _user};
          } else if (request.url.path.endsWith('/profile')) {
            data = {'profile': _user};
          } else if (request.url.path.endsWith('/dashboard')) {
            data = <String, dynamic>{};
          } else {
            data = <Object>[];
          }
          return http.Response(
            jsonEncode({'success': true, 'data': data}),
            200,
          );
        }),
      );
    });
  }
}
