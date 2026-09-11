import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const display = TextStyle(
    color: AppColors.darkText,
    fontSize: 34,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
  );

  static const screenTitle = TextStyle(
    color: AppColors.darkText,
    fontSize: 26,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const sectionTitle = TextStyle(
    color: AppColors.darkText,
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );

  static const body = TextStyle(
    color: AppColors.greyText,
    fontSize: 15,
    height: 1.4,
  );

  static const label = TextStyle(
    color: AppColors.darkText,
    fontSize: 15,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  static const caption = TextStyle(
    color: AppColors.greyText,
    fontSize: 12,
    height: 1.25,
  );
}
