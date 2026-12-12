import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppType {
  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle hero([double size = 64]) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w300,
    letterSpacing: -size * 0.03,
    height: 1.1,
    color: AppColors.textPrimary,
    fontFeatures: tabular,
  );

  static const title = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const detail = TextStyle(fontSize: 13, color: AppColors.textSecondary);
  static const header = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const body = TextStyle(fontSize: 15, color: AppColors.textSecondary);
  static const screenTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
}
