import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Every future view should read Theme.of(context), not define its own palette.
abstract final class AppTheme {
  // These surface colors also appear in Android's values/colors.xml and
  // values-night/colors.xml so the native launch background matches Flutter.
  static final light = _create(Brightness.light, AppColors.lightSurface);
  static final dark = _create(Brightness.dark, AppColors.darkSurface);

  static ThemeData _create(Brightness brightness, Color surface) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandGreen,
      brightness: brightness,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.authLink),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.authLink),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandGreen,
          foregroundColor: AppColors.onBrand,
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
