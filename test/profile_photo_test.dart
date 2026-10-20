import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenride_app/core/config/app_config.dart';
import 'package:greenride_app/core/widgets/profile_avatar.dart';
import 'package:greenride_app/features/profile/personalization_screen.dart';
import 'package:greenride_app/features/profile/profile_screen.dart';
import 'package:greenride_app/services/app_data_store.dart';
import 'package:greenride_app/services/greenride_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _profile = {
  'id': 12,
  'name': 'Alice Rider',
  'email': 'alice@example.com',
  'role': 'rider',
  'username': 'alice',
  'avatar_url': null,
};

class _ProfileApi extends GreenRideApi {
  Map<String, dynamic>? saved;
  bool fail = false;

  @override
  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> body, {
    Uint8List? avatar,
  }) async {
    saved = body;
    if (fail) {
      throw const ApiException(422, {
        'errors': {
          'avatar': ['Please upload a square photo.'],
        },
      });
    }
    return {
      'data': {
        'profile': {
          ..._profile,
          ...body,
          'avatar_url': 'https://example.com/storage/user-avatars/new.jpg',
        },
      },
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    AppDataStore.instance.clear();
  });
  tearDown(() => AppDataStore.instance.clear());

  test(
    'Self profile photo uses multipart PATCH and encodes empty optional fields',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        AppConfig.accessTokenStorageKey: 'rider-token',
      });
      final api = GreenRideApi(
        client: MockClient.streaming((request, stream) async {
          final body = await stream.bytesToString();
          expect(request.method, 'POST');
          expect(request.url.path, endsWith('/profile'));
          expect(request.headers['Authorization'], 'Bearer rider-token');
          expect(body, contains('name="_method"\r\n\r\nPATCH'));
          expect(body, contains('name="avatar"; filename="avatar.png"'));
          expect(body, contains('name="username"\r\n\r\n\r\n'));
          expect(body, isNot(contains('\r\n\r\nnull\r\n')));
          return http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode({
                  'data': {
                    'avatar_updated': true,
                    'profile': {
                      ..._profile,
                      'avatar_url': 'https://example.com/storage/user-avatars/new.jpg',
                    },
                  },
                }),
              ),
            ),
            200,
          );
        }),
      );
      addTearDown(api.close);
      await api.updateProfile({
        'username': null,
        'bio': null,
      }, avatar: Uint8List.fromList([1, 2, 3]));
    },
  );

  for (final data in [
    {'profile': _profile},
    {'avatar_updated': true, 'profile': _profile},
    {'avatar_updated': false, 'profile': {..._profile, 'avatar_url': 'https://example.com/old.jpg'}},
  ]) {
    test('Rejects an HTTP 200 that does not confirm the photo upload: $data', () async {
      final api = GreenRideApi(client: MockClient((_) async =>
        http.Response(jsonEncode({'success': true, 'data': data}), 200)));
      addTearDown(api.close);
      await expectLater(
        api.updateProfile({}, avatar: Uint8List.fromList([1, 2, 3])),
        throwsA(isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Your profile photo was not saved. Please try again.',
        )),
      );
    });
  }

  testWidgets('Settings has a read-only avatar; Personalize Profile keeps the editor', (tester) async {
    tester.view.physicalSize = const Size(600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AppDataStore.instance.profileData = _profile;
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();
    final settingsAvatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
    expect(settingsAvatar.editable, isFalse);
    expect(settingsAvatar.onTap, isNull);
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    final editorAvatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
    expect(editorAvatar.editable, isTrue);
    expect(editorAvatar.onTap, isNotNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Avatar uses the first letter and reacts to saved profile photos',
    (tester) async {
      AppDataStore.instance.profileData = _profile;
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ProfileAvatar())),
      );
      expect(find.text('A'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      final firstColor = tester
          .widget<ColoredBox>(find.byType(ColoredBox).last)
          .color;

      AppDataStore.instance.profileData = {..._profile};
      await tester.pump();
      expect(
        tester.widget<ColoredBox>(find.byType(ColoredBox).last).color,
        firstColor,
      );
      AppDataStore.instance.profileData = {
        ..._profile,
        'name': 'Bob Rider',
        'avatar_url': 'https://example.com/bob.jpg',
      };
      await tester.pumpAndSettle();
      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as NetworkImage).url, 'https://example.com/bob.jpg');
      // The test HTTP client returns an error; the fallback stays personal.
      expect(find.text('B'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final fail in [false, true]) {
    testWidgets(
      'Profile save updates the shared avatar only on success (fail=$fail)',
      (tester) async {
        tester.view.physicalSize = const Size(600, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        AppDataStore.instance.profileData = _profile;
        final api = _ProfileApi()..fail = fail;
        await tester.pumpWidget(
          MaterialApp(home: PersonalizationScreen(api: api)),
        );
        await tester.pumpAndSettle();
        expect(find.text('A'), findsOneWidget);
        await tester.ensureVisible(find.text('Save Profile'));
        await tester.tap(find.text('Save Profile'));
        await tester.pumpAndSettle();
        expect(api.saved, isNotNull);
        if (fail) {
          expect(find.text('Please upload a square photo.'), findsOneWidget);
          expect(AppDataStore.instance.profileData?['avatar_url'], isNull);
        } else {
          expect(find.text('Profile saved.'), findsOneWidget);
          expect(
            AppDataStore.instance.profileData?['avatar_url'],
            'https://example.com/storage/user-avatars/new.jpg',
          );
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
