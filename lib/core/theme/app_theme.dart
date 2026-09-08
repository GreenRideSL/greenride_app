import 'package:flutter/material.dart';

/// Every future view should read Theme.of(context), not define its own palette.
abstract final class AppTheme {
  static const _brandGreen = Color(0xFF2E7D32);

  // These surface colors also appear in Android's values/colors.xml and
  // values-night/colors.xml so the native launch background matches Flutter.
  static final light = _create(Brightness.light, const Color(0xFFF6FBF4));
  static final dark = _create(Brightness.dark, const Color(0xFF101510));

  static ThemeData _create(Brightness brightness, Color surface) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _brandGreen,
      brightness: brightness,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
    );
  }
}
