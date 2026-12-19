import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppType {
  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle hero(BuildContext context, [double size = 64]) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w300,
    letterSpacing: -size * 0.03,
    height: 1.1,
    color: context.colors.textPrimary,
    fontFeatures: tabular,
  );

  static TextStyle title(BuildContext context) =>
      TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.colors.textPrimary);
  static TextStyle detail(BuildContext context) => TextStyle(fontSize: 13, color: context.colors.textSecondary);
  static TextStyle header(BuildContext context) =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.colors.textSecondary);
  static TextStyle body(BuildContext context) => TextStyle(fontSize: 15, color: context.colors.textSecondary);
  static TextStyle screenTitle(BuildContext context) =>
      TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary);
}
