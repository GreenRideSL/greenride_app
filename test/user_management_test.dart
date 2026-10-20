import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/config/app_config.dart';
import 'package:greenride_app/features/user/add_user_screen.dart';
import 'package:greenride_app/features/user/edit_user_screen.dart';
import 'package:greenride_app/features/user/user_management_screen.dart';
import 'package:greenride_app/models/auth_user.dart';
import 'package:greenride_app/services/greenride_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _record = {
  'id': 91,
  'name': 'Database Provider',
  'email': 'database@example.com',
  'role': 'provider',
  'avatar_url': null,
};

class _UserApi extends GreenRideApi {
  final queries = <({String? query, String? role, int page})>[];
  Map<String, dynamic>? saved;
  int? updatedId;
  bool fail = false;

  @override
  Future<Map<String, dynamic>> users({
    String? query,
    String? role,
    int page = 1,
  }) async {
    queries.add((query: query, role: role, page: page));
    if (fail) {
      throw const ApiException(
        0,
        {},
        message: 'Unable to connect to GreenRide.',
      );
    }
    return {
      'data': [_record],
      'meta': {'last_page': 1, 'total_users': 1},
    };
  }

  @override
  Future<Map<String, dynamic>> createUser(
    Map<String, dynamic> body, {
    Uint8List? avatar,
  }) async {
    saved = body;
    return {
      'data': {..._record, ...body},
    };
  }

  @override
  Future<Map<String, dynamic>> updateUser(
    int id,
    Map<String, dynamic> body, {
    Uint8List? avatar,
  }) async {
    updatedId = id;
    saved = body;
    return {
      'data': {..._record, ...body},
    };
  }
}

Future<void> _openForm(WidgetTester tester, Widget form) async {
  tester.view.physicalSize = const Size(600, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push<bool>(MaterialPageRoute(builder: (_) => form)),
            child: const Text('Open form'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open form'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'user queries use bearer authentication and encoded server filters',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        AppConfig.accessTokenStorageKey: 'admin-token',
      });
      final api = GreenRideApi(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, endsWith('/users'));
          expect(request.url.queryParameters, containsPair('q', '#P-91'));
          expect(request.url.queryParameters, containsPair('role', 'provider'));
          expect(request.url.queryParameters, containsPair('page', '2'));
          expect(request.headers['Authorization'], 'Bearer admin-token');
          return http.Response(
            jsonEncode({
              'data': [_record],
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      final response = await api.users(
        query: '#P-91',
        role: 'provider',
        page: 2,
      );
      expect((response['data'] as List).single['id'], 91);
    },
  );

  test(
    'photo updates send authenticated multipart POST with PATCH override',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        AppConfig.accessTokenStorageKey: 'admin-token',
      });
      final api = GreenRideApi(
        client: MockClient.streaming((request, stream) async {
          final body = await stream.bytesToString();
          expect(request.method, 'POST');
          expect(request.url.path, endsWith('/users/91'));
          expect(request.headers['Authorization'], 'Bearer admin-token');
          expect(
            request.headers['Content-Type'],
            startsWith('multipart/form-data;'),
          );
          expect(body, contains('name="_method"\r\n\r\nPATCH'));
          expect(body, contains('name="avatar"; filename="avatar.png"'));
          expect(body, contains('name="name"\r\n\r\nUpdated Name'));
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode({'data': _record}))),
            200,
          );
        }),
      );
      addTearDown(api.close);
      await api.updateUser(91, {
        'name': 'Updated Name',
        'email': 'updated@example.com',
      }, avatar: Uint8List.fromList([1, 2, 3]));
    },
  );

  testWidgets(
    'management displays API users/count and sends search and role filters',
    (tester) async {
      final api = _UserApi();
      await tester.pumpWidget(
        MaterialApp(home: UserManagementScreen(api: api)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Database Provider'), findsOneWidget);
      expect(find.text('ID: #P-91'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Kasun Perera'), findsNothing);
      await tester.enterText(find.byType(TextField), 'database');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(api.queries.last.query, 'database');
      await tester.tap(find.text('Providers'));
      await tester.pumpAndSettle();
      expect(api.queries.last.role, 'provider');
      await tester.tap(find.byTooltip('Edit Database Provider'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, 'database@example.com'),
        findsOneWidget,
      );
      expect(find.text('Kasun Perera'), findsNothing);
    },
  );

  testWidgets('failed user load shows a working retry', (tester) async {
    final api = _UserApi()..fail = true;
    await tester.pumpWidget(MaterialApp(home: UserManagementScreen(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('Unable to connect to GreenRide.'), findsOneWidget);
    api.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Database Provider'), findsOneWidget);
  });

  testWidgets('add validates confirmation and submits the entered account', (
    tester,
  ) async {
    final api = _UserApi();
    await _openForm(tester, AddUserScreen(api: api));
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Created Provider');
    await tester.enterText(fields.at(1), 'created@example.com');
    await tester.enterText(fields.at(2), 'SecurePassword12!');
    await tester.enterText(fields.at(3), 'DifferentPassword12!');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(api.saved, isNull);
    expect(find.text('The passwords do not match.'), findsOneWidget);
    await tester.enterText(fields.at(3), 'SecurePassword12!');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(api.saved, containsPair('name', 'Created Provider'));
    expect(api.saved, containsPair('role', 'provider'));
    expect(
      api.saved,
      containsPair('password_confirmation', 'SecurePassword12!'),
    );
    expect(find.byType(AddUserScreen), findsNothing);
  });

  testWidgets(
    'edit updates the selected database user and preserves their role',
    (tester) async {
      final api = _UserApi();
      await _openForm(
        tester,
        EditUserScreen(user: AuthUser.fromJson(_record), api: api),
      );
      expect(
        find.widgetWithText(TextField, 'database@example.com'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).first, 'Updated Provider');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.updatedId, 91);
      expect(api.saved, {
        'name': 'Updated Provider',
        'email': 'database@example.com',
      });
      expect(find.byType(EditUserScreen), findsNothing);
    },
  );
}
