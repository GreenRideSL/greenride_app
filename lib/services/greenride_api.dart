import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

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
  static Future<void> Function()? onUnauthorized;

  GreenRideApi({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  final http.Client _client;
  final FlutterSecureStorage _storage;

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final base = Uri.tryParse(AppConfig.apiBaseUrl);
    final localHttpHost = base != null &&
        const {'localhost', '127.0.0.1', '10.0.2.2', '10.0.3.2'}
            .contains(base.host);
    final validTransport = base?.scheme == 'https' ||
        (base?.scheme == 'http' && localHttpHost);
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
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 204) return <String, dynamic>{};

      Map<String, dynamic> decoded = <String, dynamic>{};
      if (response.bodyBytes.isNotEmpty) {
        final value = jsonDecode(utf8.decode(response.bodyBytes));
        if (value is Map<String, dynamic>) decoded = value;
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      if (response.statusCode == 401) {
        await _storage.delete(key: AppConfig.accessTokenStorageKey);
        await onUnauthorized?.call();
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
      throw const ApiException(0, {}, message: 'Unable to connect to GreenRide.');
    } on FormatException {
      throw const ApiException(0, {}, message: 'The API returned an invalid response.');
    }
  }

  Future<Map<String, dynamic>> profile() => request('GET', '/profile');

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) =>
      request('PATCH', '/profile', body: body);

  Future<Map<String, dynamic>> dashboard() => request('GET', '/dashboard');

  Future<Map<String, dynamic>> rides({
    String? purpose,
    int page = 1,
    int perPage = 50,
  }) =>
      request('GET', '/rides', query: {
        if (purpose != null && purpose.isNotEmpty) 'purpose': purpose,
        'page': '$page',
        'per_page': '$perPage',
      });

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
      request('GET', '/rental-shops', query: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (location != null && location.isNotEmpty) 'location': location,
        'per_page': '50',
      });

  Future<Map<String, dynamic>> rentalShop(int id) =>
      request('GET', '/rental-shops/$id');

  Future<Map<String, dynamic>> rentalBikes({String? type, int? shopId}) =>
      request('GET', '/rental-bikes', query: {
        if (type != null && type.isNotEmpty) 'type': type,
        if (shopId != null) 'shop_id': '$shopId',
        'per_page': '50',
      });

  Future<Map<String, dynamic>> rentalBike(int id) =>
      request('GET', '/rental-bikes/$id');

  Future<Map<String, dynamic>> rentalQuote(Map<String, dynamic> body) =>
      request('POST', '/rental-quotes', body: body);

  Future<Map<String, dynamic>> reservations({String tab = 'upcoming'}) =>
      request('GET', '/reservations', query: {'tab': tab, 'per_page': '50'});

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

  void close() => _client.close();
}
