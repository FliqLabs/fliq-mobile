import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The iPhone's type, on Android. SF Pro can't ship here, so Inter (SIL Open Font License) takes its place: the closest
/// match in shape and spacing. Sizes and weights are the iPhone's own, point for point.
abstract final class AppType {
  static const family = 'Inter';

  /// The iPhone's `monospacedDigit()`: amounts don't jiggle as they change.
  static const tabular = [FontFeature.tabularFigures()];

  /// SF Pro tracks text a little tighter than Inter draws it, and tighter still as it grows. Material's own letter
  /// spacing is wider again, so every style starts from SF's tracking instead.
  static double tracking(double size) => switch (size) {
    < 12 => 0.06,
    < 14 => -0.08,
    < 16 => -0.2,
    < 20 => -0.35,
    < 28 => -0.45,
    _ => -size * 0.022,
  };

  static TextTheme tracked(TextTheme theme) {
    TextStyle? track(TextStyle? style) => style?.copyWith(letterSpacing: tracking(style.fontSize ?? 15));
    return theme.copyWith(
      displayLarge: track(theme.displayLarge),
      displayMedium: track(theme.displayMedium),
      displaySmall: track(theme.displaySmall),
      headlineLarge: track(theme.headlineLarge),
      headlineMedium: track(theme.headlineMedium),
      headlineSmall: track(theme.headlineSmall),
      titleLarge: track(theme.titleLarge),
      titleMedium: track(theme.titleMedium),
      titleSmall: track(theme.titleSmall),
      // Text with no style of its own takes bodyMedium's, whatever its size: SF's tracking at 15, the iPhone's most
      // used size.
      bodyLarge: track(theme.bodyLarge),
      bodyMedium: theme.bodyMedium?.copyWith(letterSpacing: tracking(15)),
      bodySmall: track(theme.bodySmall),
      labelLarge: track(theme.labelLarge),
      labelMedium: track(theme.labelMedium),
      labelSmall: track(theme.labelSmall),
    );
  }

  /// The balance and every big amount: light, with digits of one width, as the iPhone's `Theme.hero`.
  static TextStyle hero(BuildContext context, [double size = 64]) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w300,
    letterSpacing: -size * 0.045,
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
      TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary, letterSpacing: -0.43);
}
