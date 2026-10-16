import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_mode.dart';
import '../models/auth_user.dart';
import '../core/config/app_config.dart';
import '../services/auth_api.dart';
import '../services/greenride_api.dart';
import '../services/app_data_store.dart';

enum SessionStatus { restoring, signedOut, signedIn, retry }

/// Application-owned session. The token stays private; views only see the user.
class SessionController extends ChangeNotifier {
  SessionController() {
    GreenRideApi.onUnauthorized = () async {
      final token = _token;
      if (token != null) await _clearSession(token);
    };
  }

  final _api = AuthApi();
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  static const _tokenKey = AppConfig.accessTokenStorageKey;

  SessionStatus status = SessionStatus.restoring;
  AuthUser? user;
  String? error;
  bool busy = false;
  String? _token;
  bool _disposed = false;
  DateTime? _retryAt;
  Timer? _timer;

  int get retrySeconds {
    final remaining = _retryAt?.difference(DateTime.now()).inMilliseconds ?? 0;
    return remaining > 0 ? (remaining / 1000).ceil() : 0;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _showError(AuthException failure) {
    if (_disposed) return;
    error = failure.message;
    _timer?.cancel();
    final seconds = failure.retryAfter;
    _retryAt = seconds == null
        ? null
        : DateTime.now().add(Duration(seconds: seconds));
    if (seconds != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (retrySeconds == 0) timer.cancel();
        _notify();
      });
    }
  }

  Future<void> restore() async {
    if (busy || retrySeconds > 0 || status == SessionStatus.signedIn) return;
    busy = true;
    status = SessionStatus.restoring;
    error = null;
    _notify();
    try {
      try {
        _token = await _storage.read(key: _tokenKey);
      } catch (_) {
        throw const AuthException(
          "We couldn't read your saved sign-in securely. Please try again.",
        );
      }
      final token = _token;
      if (_disposed) return;
      if (token == null || token.isEmpty) {
        status = SessionStatus.signedOut;
      } else {
        try {
          final restoredUser = await _api.currentUser(token);
          if (_token != token || _disposed) return;
          user = restoredUser;
          AppDataStore.instance.seedUser(restoredUser);
          await AppDataStore.instance.preload();
          status = SessionStatus.signedIn;
        } on AuthException catch (failure) {
          if (_token != token || _disposed) return;
          if (failure.status == 401) {
            await _clearSession(token);
          } else {
            rethrow;
          }
        }
      }
    } on AuthException catch (failure) {
      status = SessionStatus.retry;
      _showError(failure);
    } catch (_) {
      status = SessionStatus.retry;
      _showError(
        const AuthException('Something went wrong. Please try again.'),
      );
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> authenticate(AuthMode mode, Map<String, String> fields) async {
    if (busy || status != SessionStatus.signedOut) {
      throw const AuthException(
        'Please wait for the current request to finish.',
      );
    }
    busy = true;
    try {
      final session = await _api.authenticate(mode, fields);
      try {
        // Preserve the entire opaque Sanctum token, including the id| prefix.
        await _storage.write(key: _tokenKey, value: session.token);
      } catch (_) {
        throw const AuthException(
          "We couldn't save your sign-in securely. Please try again.",
        );
      }
      if (_disposed) return;
      _token = session.token;
      user = session.user;
      AppDataStore.instance.clear();
      AppDataStore.instance.seedUser(session.user);
      await AppDataStore.instance.preload();
      error = null;
      status = SessionStatus.signedIn;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> logout() async {
    final token = _token;
    if (busy || retrySeconds > 0 || token == null) return;
    busy = true;
    error = null;
    _notify();
    try {
      try {
        await _api.logout(token);
      } on AuthException catch (failure) {
        if (failure.status != 401) rethrow;
      }
      await _clearSession(token);
    } on AuthException catch (failure) {
      if (_token == token) _showError(failure);
    } catch (_) {
      _showError(
        const AuthException('Something went wrong. Please try again.'),
      );
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> _clearSession(String token) async {
    // A delayed response for a previous token must not clear a newer session.
    if (_token != token || _disposed) return;
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {
      throw const AuthException(
        "We couldn't remove your saved sign-in securely. Please try again.",
      );
    }
    if (_token != token || _disposed) return;
    _token = null;
    user = null;
    AppDataStore.instance.clear();
    error = null;
    status = SessionStatus.signedOut;
    _retryAt = null;
    _timer?.cancel();
  }

  @override
  void dispose() {
    _disposed = true;
    if (GreenRideApi.onUnauthorized != null) {
      GreenRideApi.onUnauthorized = null;
    }
    _timer?.cancel();
    super.dispose();
  }
}
