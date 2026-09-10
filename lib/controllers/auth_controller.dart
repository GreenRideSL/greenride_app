import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/auth_mode.dart';
import '../services/auth_api.dart';

/// Form state and validation. Laravel's field errors remain authoritative.
class AuthController extends ChangeNotifier {
  AuthMode _mode = AuthMode.signIn;
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool busy = false;
  String? error;
  Map<String, List<String>> fieldErrors = {};
  DateTime? _retryAt;
  Timer? _timer;
  bool _disposed = false;

  int get retrySeconds {
    final remaining = _retryAt?.difference(DateTime.now()).inMilliseconds ?? 0;
    return remaining > 0 ? (remaining / 1000).ceil() : 0;
  }

  bool get canSubmit => !busy && retrySeconds == 0;

  String? get message => retrySeconds > 0
      ? 'Too many attempts. Please try again in $retrySeconds seconds.'
      : error;

  void clearFieldError(String field) {
    fieldErrors.remove(field);
    // Changing either password also invalidates an earlier mismatch error.
    if (field == 'password_confirmation') fieldErrors.remove('password');
    if (field == 'password') fieldErrors.remove('password_confirmation');
    if (retrySeconds == 0) error = null;
    notifyListeners();
  }

  Future<void> submit(Future<void> Function() action) async {
    if (!canSubmit) return;
    busy = true;
    error = null;
    fieldErrors = {};
    notifyListeners();
    try {
      await action();
    } on AuthException catch (failure) {
      if (_disposed) return;
      error = failure.message;
      fieldErrors = Map.of(failure.fields);
      final seconds = failure.retryAfter;
      if (seconds != null) {
        _retryAt = DateTime.now().add(Duration(seconds: seconds));
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (retrySeconds == 0) timer.cancel();
          if (!_disposed) notifyListeners();
        });
      }
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  AuthMode get mode => _mode;
  bool get acceptedTerms => _acceptedTerms;
  bool get showTermsError => _showTermsError;

  void selectMode(AuthMode mode) {
    if (busy || mode == _mode) return;
    _mode = mode;
    _acceptedTerms = false;
    _showTermsError = false;
    fieldErrors = {};
    if (retrySeconds == 0) error = null;
    notifyListeners();
  }

  void acceptTerms(bool value) {
    _acceptedTerms = value;
    _showTermsError = false;
    notifyListeners();
  }

  bool validateConsent() {
    _showTermsError = _mode.isRegister && !_acceptedTerms;
    notifyListeners();
    return !_showTermsError;
  }

  String? validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Enter your full name.';
    if (name.runes.length > 255) return 'Use at most 255 characters.';
    return null;
  }

  String? validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Enter your email address.';
    if (email.runes.length > 255) return 'Use at most 255 characters.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    if (value.contains('\u0000') || utf8.encode(value).length > 72) {
      return 'Use at most 72 UTF-8 bytes and no null characters.';
    }
    if (_mode.isRegister) {
      if (value.runes.length < 12) return 'Use at least 12 characters.';
      if (!RegExp(r'\p{Ll}', unicode: true).hasMatch(value) ||
          !RegExp(r'\p{Lu}', unicode: true).hasMatch(value)) {
        return 'Include an uppercase and a lowercase letter.';
      }
      if (!RegExp(r'\p{N}', unicode: true).hasMatch(value)) {
        return 'Include a number.';
      }
      if (!RegExp(r'[\p{P}\p{S}]', unicode: true).hasMatch(value)) {
        return 'Include a symbol.';
      }
    }
    return null;
  }

  String? validateConfirmation(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirm your password.';
    return value == password ? null : 'Passwords do not match.';
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
