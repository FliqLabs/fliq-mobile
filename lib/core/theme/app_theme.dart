import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_type.dart';

abstract final class AppTheme {
  static ThemeData get dark => _build(FliqColors.dark);

  static ThemeData get light => _build(FliqColors.light);

  /// Status bar and navigation bar icons that read on the given colours.
  static SystemUiOverlayStyle overlayFor(FliqColors c) => SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
    statusBarBrightness: c.brightness,
    systemNavigationBarColor: c.ground.colors.last,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
  );

  static ThemeData _build(FliqColors c) {
    // Inter stands in for the iPhone's SF Pro, which can't ship on Android.
    final base = ThemeData(brightness: c.brightness, useMaterial3: true, fontFamily: AppType.family);
    return base.copyWith(
      scaffoldBackgroundColor: c.canvas,
      extensions: [c],
      colorScheme: base.colorScheme.copyWith(
        primary: c.inverse,
        onPrimary: c.onInverse,
        surface: c.surface,
        error: c.danger,
      ),
      textTheme: AppType.tracked(base.textTheme).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary),
      appBarTheme: AppBarTheme(
        titleTextStyle: base.textTheme.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary, size: 22),
        centerTitle: true,
        systemOverlayStyle: overlayFor(c),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.fieldFill,
        hintStyle: base.textTheme.bodyLarge?.copyWith(fontSize: 17, color: c.textTertiary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
        border: _field(c.hairline),
        enabledBorder: _field(c.hairline),
        focusedBorder: _field(c.outlineStroke),
        errorBorder: _field(c.warning),
        focusedErrorBorder: _field(c.warning),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerColor: c.listDivider,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.sheet,
        showDragHandle: true,
        dragHandleColor: c.textTertiary,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.textPrimary),
    );
  }

  static OutlineInputBorder _field(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: color),
  );
}
