import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';

import '../core/config/app_config.dart';

/// A server failure that preserves the status and validation payload without
/// exposing raw response text to the UI.
class ApiException implements Exception {
  const ApiException(
    this.statusCode,
    this.body, {
    this.retryAfter,
    this.message,
  });

  final int statusCode;
  final Map<String, dynamic> body;
  final int? retryAfter;
  final String? message;

  bool get isUnauthorized => statusCode == 401;
}

/// Authenticated API access for feature screens. IDs and retry UUIDs remain
/// caller-owned so a logical operation can be safely retried.
class GreenRideApi {
  static Future<void> Function(String? token)? onUnauthorized;
  static http.Client? _sharedClient;

  GreenRideApi({http.Client? client, FlutterSecureStorage? storage})
    : _providedClient = client,
      _storage = storage ?? const FlutterSecureStorage();

  final http.Client? _providedClient;
  // Keep native connections warm across screen navigation.
  http.Client get _client =>
      _providedClient ?? (_sharedClient ??= http.Client());
  final FlutterSecureStorage _storage;

  static void resetConnections() {
    _sharedClient?.close();
    _sharedClient = null;
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Uint8List? avatar,
    List<Uint8List>? images,
  }) async {
    final base = Uri.tryParse(AppConfig.apiBaseUrl);
    final localHttpHost =
        base != null &&
        const {
          'localhost',
          '127.0.0.1',
          '10.0.2.2',
          '10.0.3.2',
        }.contains(base.host);
    final validTransport =
        base?.scheme == 'https' || (base?.scheme == 'http' && localHttpHost);
    if (base == null ||
        !validTransport ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw const ApiException(0, {}, message: 'Invalid API configuration.');
    }

    final pathPrefix = base.path.replaceFirst(RegExp(r'/+$'), '');
    final uri = base.replace(
      path: '$pathPrefix$path',
      queryParameters: query == null || query.isEmpty ? null : query,
    );
    final token = await _storage.read(key: AppConfig.accessTokenStorageKey);
    final http.BaseRequest request;
    if (avatar != null || images != null) {
      // PHP parses multipart POSTs; Laravel's method override handles updates.
      request = http.MultipartRequest('POST', uri)
        ..fields.addAll({
          if (images != null)
            'payload': jsonEncode(body ?? {})
          else
            for (final entry in (body ?? <String, dynamic>{}).entries)
              entry.key: entry.value?.toString() ?? '',
          if (method != 'POST') '_method': method,
        })
        ..files.addAll([
          if (avatar != null)
            http.MultipartFile.fromBytes(
              'avatar',
              avatar,
              filename: 'avatar.png',
            ),
          for (final photo in images ?? <Uint8List>[])
            http.MultipartFile.fromBytes(
              'images[]',
              photo,
              filename: 'photo.png',
            ),
        ]);
    } else {
      request = http.Request(method, uri);
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        (request as http.Request).body = jsonEncode(body);
      }
    }
    request.followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    try {
      // Retry reads once for transient failures, within the same time budget.
      final client = method == 'GET'
          ? RetryClient(
              _client,
              retries: 1,
              when: (response) =>
                  const {502, 503, 504}.contains(response.statusCode) &&
                  !response.headers.containsKey('retry-after'),
              whenError: (error, _) => error is http.ClientException,
              delay: (_) => const Duration(milliseconds: 250),
            )
          : _client;
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            Duration(seconds: avatar == null && images == null ? 12 : 45),
          );
      if (response.statusCode == 204) return <String, dynamic>{};

      // An expired session must be handled even when a proxy returns no JSON.
      if (response.statusCode == 401) {
        final handler = onUnauthorized;
        if (handler != null) {
          await handler(token);
        } else if (await _storage.read(key: AppConfig.accessTokenStorageKey) ==
            token) {
          await _storage.delete(key: AppConfig.accessTokenStorageKey);
        }
        throw const ApiException(
          401,
          {},
          message: 'Your session has ended. Please sign in again.',
        );
      }

      Map<String, dynamic> decoded = <String, dynamic>{};
      if (response.bodyBytes.isNotEmpty) {
        final value = jsonDecode(utf8.decode(response.bodyBytes));
        if (value is Map<String, dynamic>) decoded = value;
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      throw ApiException(
        response.statusCode,
        decoded,
        retryAfter: int.tryParse(response.headers['retry-after'] ?? ''),
        message: decoded['message'] as String?,
      );
    } on TimeoutException {
      throw const ApiException(0, {}, message: 'The request timed out.');
    } on http.ClientException {
      throw const ApiException(
        0,
        {},
        message: 'Unable to connect to GreenRide.',
      );
    } on FormatException {
      throw const ApiException(
        0,
        {},
        message: 'The API returned an invalid response.',
      );
    }
  }

  Future<Map<String, dynamic>> profile() => request('GET', '/profile');

  Future<Map<String, dynamic>> myShop() => request('GET', '/my-shop');

  Future<Map<String, dynamic>> publishShop(int id, {bool published = true}) =>
      request(
        'POST',
        '/rental-shops/$id/${published ? 'publish' : 'unpublish'}',
      );

  Future<Map<String, dynamic>> saveShop(
    Map<String, dynamic> body, {
    int? id,
    List<Uint8List> images = const [],
  }) => request(
    id == null ? 'POST' : 'PATCH',
    id == null ? '/my-shop' : '/rental-shops/$id',
    body: body,
    images: images,
  );

  Future<Map<String, dynamic>> deleteShop(int id) =>
      request('DELETE', '/rental-shops/$id');

  Future<Map<String, dynamic>> saveRentalBike(
    Map<String, dynamic> body, {
    int? id,
    List<Uint8List> images = const [],
  }) => request(
    id == null ? 'POST' : 'PATCH',
    id == null ? '/my-shop/bikes' : '/rental-bikes/$id',
    body: body,
    images: images,
  );

  Future<Map<String, dynamic>> deleteRentalBike(int id) =>
      request('DELETE', '/rental-bikes/$id');

  Future<Map<String, dynamic>> users({
    String? query,
    String? role,
    int page = 1,
  }) => request(
    'GET',
    '/users',
    query: {
      if (query != null && query.isNotEmpty) 'q': query,
      'role': ?role,
      'page': '$page',
      'per_page': '50',
    },
  );

  Future<Map<String, dynamic>> createUser(
    Map<String, dynamic> body, {
    Uint8List? avatar,
  }) => request('POST', '/users', body: body, avatar: avatar);

  Future<Map<String, dynamic>> updateUser(
    int id,
    Map<String, dynamic> body, {
    Uint8List? avatar,
  }) => request('PATCH', '/users/$id', body: body, avatar: avatar);

  Future<Map<String, dynamic>> deleteUser(int id) =>
      request('DELETE', '/users/$id');

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> body, {
    Uint8List? avatar,
  }) async {
    // Send photos as a real multipart POST so PHP always parses the file.
    final response = await request(
      avatar == null ? 'PATCH' : 'POST',
      '/profile',
      body: body,
      avatar: avatar,
    );
    if (avatar != null) {
      final data = response['data'];
      final profile = data is Map<String, dynamic> ? data['profile'] : null;
      final url = profile is Map<String, dynamic>
          ? profile['avatar_url']
          : null;
      if (data is! Map<String, dynamic> ||
          data['avatar_updated'] != true ||
          url is! String ||
          url.trim().isEmpty) {
        throw const ApiException(
          0,
          {},
          message: 'Your profile photo was not saved. Please try again.',
        );
      }

      // Confirm persistence with a separate read rather than trusting the
      // update response or the locally selected image.
      final savedResponse = await this.profile();
      final savedData = savedResponse['data'];
      final savedProfile = savedData is Map<String, dynamic>
          ? savedData['profile']
          : null;
      if (savedProfile is! Map<String, dynamic> ||
          savedProfile['id'] != profile!['id'] ||
          savedProfile['avatar_url'] != url) {
        throw const ApiException(
          0,
          {},
          message:
              'Unable to confirm the saved profile photo. Please try again.',
        );
      }

      final imageUri = Uri.tryParse(url);
      if (imageUri == null ||
          !imageUri.hasScheme ||
          !imageUri.hasAuthority ||
          imageUri.origin != Uri.parse(AppConfig.apiBaseUrl).origin) {
        throw const ApiException(
          0,
          {},
          message: 'The server returned an invalid profile photo URL.',
        );
      }
      try {
        final image = await _client
            .get(imageUri)
            .timeout(const Duration(seconds: 15));
        if (image.statusCode != 200 ||
            image.bodyBytes.isEmpty ||
            !(image.headers['content-type'] ?? '').startsWith('image/')) {
          throw const ApiException(
            0,
            {},
            message: 'The photo was saved but cannot be loaded from the server. Please try again.',
          );
        }
      } on TimeoutException {
        throw const ApiException(
          0,
          {},
          message:
              'The photo was saved but loading it timed out. Please try again.',
        );
      } on http.ClientException {
        throw const ApiException(
          0,
          {},
          message: 'The photo was saved but could not be loaded. Please check your connection.',
        );
      }
      return savedResponse;
    }
    return response;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) => request(
    'PATCH',
    '/profile',
    body: {
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': passwordConfirmation,
    },
  );

  Future<Map<String, dynamic>> dashboard() => request('GET', '/dashboard');

  Future<Map<String, dynamic>> rides({
    String? purpose,
    int page = 1,
    int perPage = 50,
  }) => request(
    'GET',
    '/rides',
    query: {
      if (purpose != null && purpose.isNotEmpty) 'purpose': purpose,
      'page': '$page',
      'per_page': '$perPage',
    },
  );

  Future<Map<String, dynamic>> ridePolicy() => request('GET', '/rides/policy');

  Future<Map<String, dynamic>> ride(int id) => request('GET', '/rides/$id');

  Future<Map<String, dynamic>> rideRoute(int id) =>
      request('GET', '/rides/$id/route');

  Future<Map<String, dynamic>> createRide(Map<String, dynamic> body) =>
      request('POST', '/rides', body: body);

  Future<Map<String, dynamic>> goals({String? status}) => request(
    'GET',
    '/goals',
    query: status == null ? null : {'status': status},
  );

  Future<Map<String, dynamic>> createGoal(Map<String, dynamic> body) =>
      request('POST', '/goals', body: body);

  Future<Map<String, dynamic>> achievements() =>
      request('GET', '/achievements');

  Future<Map<String, dynamic>> rentalShops({String? query, String? location}) =>
      request(
        'GET',
        '/rental-shops',
        query: {
          if (query != null && query.isNotEmpty) 'q': query,
          if (location != null && location.isNotEmpty) 'location': location,
          'per_page': '50',
        },
      );

  Future<Map<String, dynamic>> rentalShop(int id) =>
      request('GET', '/rental-shops/$id');

  Future<Map<String, dynamic>> rentalBikes({String? type, int? shopId}) =>
      request(
        'GET',
        '/rental-bikes',
        query: {
          if (type != null && type.isNotEmpty) 'type': type,
          if (shopId != null) 'shop_id': '$shopId',
          'per_page': '50',
        },
      );

  Future<Map<String, dynamic>> rentalBike(int id) =>
      request('GET', '/rental-bikes/$id');

  Future<Map<String, dynamic>> rentalQuote(Map<String, dynamic> body) =>
      request('POST', '/rental-quotes', body: body);

  Future<Map<String, dynamic>> reservations({
    String tab = 'upcoming',
    int page = 1,
  }) => request(
    'GET',
    '/reservations',
    query: {'tab': tab, 'page': '$page', 'per_page': '20'},
  );

  Future<Map<String, dynamic>> managedReservations({
    String tab = 'pending',
    int page = 1,
  }) => request(
    'GET',
    '/provider/reservations',
    query: {'tab': tab, 'page': '$page', 'per_page': '20'},
  );

  Future<Map<String, dynamic>> reservationAction(int id, String action) =>
      request(
        'POST',
        '/provider/reservations/$id/action',
        body: {'action': action},
      );

  Future<Map<String, dynamic>> rescheduleQuote(
    int id,
    Map<String, dynamic> body,
  ) => request('POST', '/reservations/$id/reschedule-quote', body: body);

  Future<Map<String, dynamic>> rescheduleReservation(int id, int quoteId) =>
      request(
        'POST',
        '/reservations/$id/reschedule',
        body: {'quote_id': quoteId},
      );

  Future<Map<String, dynamic>> reservation(int id) =>
      request('GET', '/reservations/$id');

  Future<Map<String, dynamic>> createReservation(Map<String, dynamic> body) =>
      request('POST', '/reservations', body: body);

  Future<Map<String, dynamic>> cancelReservation(int id) =>
      request('POST', '/reservations/$id/cancel');

  Future<Map<String, dynamic>> setBikeFavorite(int id, bool favorite) =>
      request(favorite ? 'PUT' : 'DELETE', '/favorites/bikes/$id');

  Future<Map<String, dynamic>> setShopFavorite(int id, bool favorite) =>
      request(favorite ? 'PUT' : 'DELETE', '/favorites/shops/$id');

  Future<Map<String, dynamic>> emergencyContacts() =>
      request('GET', '/emergency-contacts');

  void close() => _providedClient?.close();
}
