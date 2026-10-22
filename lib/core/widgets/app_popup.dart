import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Keeps popup surfaces and controls readable regardless of the device theme.
class AppPopup extends StatelessWidget {
  const AppPopup({super.key, required this.child});

  final Widget child;

  static Widget builder(BuildContext context, Widget? child) =>
      AppPopup(child: child ?? const SizedBox.shrink());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors =
        ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
          brightness: Brightness.light,
          surface: AppColors.white,
        ).copyWith(
          primary: AppColors.primaryGreen,
          onPrimary: AppColors.white,
          onSurface: AppColors.darkText,
          onSurfaceVariant: AppColors.greyText,
          outline: AppColors.lightBorder,
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );

    return Theme(
      data: theme.copyWith(
        brightness: Brightness.light,
        colorScheme: colors,
        textTheme: theme.textTheme.apply(
          bodyColor: AppColors.darkText,
          displayColor: AppColors.darkText,
        ),
        iconTheme: theme.iconTheme.copyWith(color: AppColors.primaryGreen),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 16,
          shadowColor: const Color(0x40101828),
          shape: shape,
          titleTextStyle: const TextStyle(
            color: AppColors.darkText,
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
          contentTextStyle: const TextStyle(
            color: AppColors.greyText,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: AppColors.softGrey,
          labelStyle: const TextStyle(color: AppColors.greyText),
          hintStyle: const TextStyle(color: AppColors.greyText),
          floatingLabelStyle: const TextStyle(color: AppColors.primaryGreen),
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.primaryGreen,
          selectionColor: AppColors.mutedGreen,
          selectionHandleColor: AppColors.primaryGreen,
        ),
        datePickerTheme: theme.datePickerTheme.copyWith(
          backgroundColor: AppColors.white,
          surfaceTintColor: Colors.transparent,
          shape: shape,
        ),
        timePickerTheme: theme.timePickerTheme.copyWith(
          backgroundColor: AppColors.white,
          shape: shape,
        ),
      ),
      child: child,
    );
  }
}
