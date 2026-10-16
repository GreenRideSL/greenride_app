import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/auth_mode.dart';
import '../models/auth_user.dart';

/// Safe, UI-ready failures. Never includes request bodies or raw server output.
class AuthException implements Exception {
  const AuthException(
    this.message, {
    this.status,
    this.fields = const {},
    this.retryAfter,
  });

  final String message;
  final int? status;
  final Map<String, List<String>> fields;
  final int? retryAfter;
}

/// The only class that knows HTTP routes, headers, and response envelopes.
class AuthApi {
  Future<({AuthUser user, String token})> authenticate(
    AuthMode mode,
    Map<String, String> fields,
  ) async {
    final data = await _request(
      'POST',
      mode.isRegister ? '/auth/register' : '/auth/login',
      body: fields,
      expectedStatus: mode.isRegister ? 201 : 200,
    );
    try {
      final payload = data['data'] as Map<String, dynamic>;
      final token = payload['access_token'];
      if (token is! String ||
          token.isEmpty ||
          payload['token_type'] != 'Bearer') {
        throw const FormatException('Invalid session response');
      }
      return (user: AuthUser.fromJson(payload['user']), token: token);
    } catch (_) {
      throw const AuthException('Something went wrong. Please try again.');
    }
  }

  Future<AuthUser> currentUser(String token) async {
    final data = await _request('GET', '/auth/me', token: token);
    try {
      return AuthUser.fromJson((data['data'] as Map<String, dynamic>)['user']);
    } catch (_) {
      throw const AuthException('Something went wrong. Please try again.');
    }
  }

  Future<void> logout(String token) async {
    await _request('POST', '/auth/logout', token: token);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    String? token,
    Map<String, String>? body,
    int expectedStatus = 200,
  }) async {
    final base = Uri.tryParse(AppConfig.apiBaseUrl);
    final localHttpHost = base != null &&
        const {'localhost', '127.0.0.1', '10.0.2.2', '10.0.3.2'}
            .contains(base.host);
    final secureTransport = base?.scheme == 'https';
    final localDevelopmentTransport = base?.scheme == 'http' && localHttpHost;
    if (base == null ||
        (!secureTransport && !localDevelopmentTransport) ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw const AuthException(
        'Unable to complete the request. Please try again later.',
      );
    }
    final uri = base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}$path',
    );
    final client = http.Client();
    try {
      // A client per request is closed on timeout. No automatic POST retries.
      final request = http.Request(method, uri)..followRedirects = false;
      request.headers['Accept'] = 'application/json';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
      Map<String, dynamic>? json;
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) json = decoded;
      } on FormatException {
        // Azure and proxies may return HTML or no body at all.
      }
      final status = response.statusCode;
      if (status == expectedStatus && json?['success'] == true) return json!;
      if (status == 422) {
        final errors = <String, List<String>>{};
        if (json?['errors'] case Map<String, dynamic> fields) {
          for (final entry in fields.entries) {
            if (entry.value is List) {
              final messages = (entry.value as List)
                  .whereType<String>()
                  .toList();
              if (messages.isNotEmpty) errors[entry.key] = messages;
            }
          }
        }
        throw AuthException(
          'Please check the highlighted fields.',
          status: status,
          fields: errors,
        );
      }
      if (status == 401) {
        throw AuthException(
          path == '/auth/login'
              ? 'Invalid email or password.'
              : 'Your session has ended. Please sign in again.',
          status: status,
        );
      }
      if (status == 429) {
        final seconds = int.tryParse(response.headers['retry-after'] ?? '');
        throw AuthException(
          'Too many attempts. Please wait and try again.',
          status: status,
          retryAfter: seconds != null && seconds > 0 ? seconds : null,
        );
      }
      if (status >= 500) {
        throw AuthException(
          'The service is temporarily unavailable. Please try again later.',
          status: status,
        );
      }
      if (status == 404 || status == 405) {
        debugPrint('GreenRide API route mismatch: $method $path ($status)');
        throw AuthException(
          'Unable to complete the request. Please try again later.',
          status: status,
        );
      }
      throw AuthException(
        'Something went wrong. Please try again.',
        status: status,
      );
    } on TimeoutException {
      throw const AuthException('The request timed out. Please try again.');
    } on http.ClientException {
      throw const AuthException(
        'Unable to connect. Check your internet connection and try again.',
      );
    } finally {
      client.close();
    }
  }
}
