import 'package:flutter/material.dart';

/// Colours that stay the same in light and dark: the brand, avatar tints and the brand gradient.
/// Everything that follows the appearance lives in [FliqColors]; read it with `context.colors`.
abstract final class AppColors {
  static const brand = Color(0xFF7158FF);
  static const brandGlow = Color(0xFF5A50FF);

  static const avatarTints = [
    Color(0xFFF2A36B),
    Color(0xFF8FB4FF),
    Color(0xFF6FD3A8),
    Color(0xFFC9A6FF),
    Color(0xFFF28B9B),
    Color(0xFFE8D27A),
  ];

  static const brandGradient = RadialGradient(colors: [Color(0xFFD2C4FF), Color(0xFF7158FF), Color(0xFF1E2CFF)]);
}

/// Every colour that changes with the appearance. [dark] is the original fliq look; [light] mirrors it.
@immutable
final class FliqColors extends ThemeExtension<FliqColors> {
  const FliqColors({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.field,
    required this.fieldFill,
    required this.hairline,
    required this.rowDivider,
    required this.listDivider,
    required this.sheet,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textTertiary,
    required this.textDisabled,
    required this.strokeDisabled,
    required this.confirmed,
    required this.confirmedFill,
    required this.warning,
    required this.danger,
    required this.glassFill,
    required this.glassStroke,
    required this.outlineStroke,
    required this.pressHalo,
    required this.softFill,
    required this.softEdge,
    required this.softInset,
    required this.inverse,
    required this.onInverse,
    required this.shadow,
    required this.frostChip,
    required this.markFill,
    required this.groundRing,
    required this.ground,
    required this.onboardingGround,
  });

  final Brightness brightness;

  /// The screen behind everything: black in dark, white in light.
  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color field;
  final Color fieldFill;
  final Color hairline;
  final Color rowDivider;
  final Color listDivider;
  final Color sheet;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textTertiary;
  final Color textDisabled;
  final Color strokeDisabled;

  final Color confirmed;

  /// The soft background behind a green label.
  final Color confirmedFill;
  final Color warning;
  final Color danger;

  final Color glassFill;
  final Color glassStroke;
  final Color outlineStroke;
  final Color pressHalo;

  final Color softFill;
  final Color softEdge;
  final Color softInset;

  /// The strongest fill, for the main button and picked chips: white in dark, near-black in light.
  final Color inverse;

  /// Text and icons on [inverse].
  final Color onInverse;

  /// Drop shadow under floating buttons.
  final Color shadow;

  /// A chip sitting on a tinted card.
  final Color frostChip;

  /// A small round mark behind an icon.
  final Color markFill;

  /// A ring that cuts a badge out of the onboarding ground.
  final Color groundRing;

  final LinearGradient ground;
  final LinearGradient onboardingGround;

  bool get isDark => brightness == Brightness.dark;

  /// The ink colour at a given alpha (0 to 255): white-alpha in dark, black-alpha in light.
  Color ink(int alpha) => (isDark ? Colors.white : Colors.black).withAlpha(alpha);

  /// The ink colour at an opacity from 0 to 1, like the iPhone's `Theme.wash`.
  Color wash(double opacity) => ink((opacity.clamp(0.0, 1.0) * 255).round());

  static const dark = FliqColors(
    brightness: Brightness.dark,
    canvas: Colors.black,
    surface: Color(0xFF1A1A1A),
    surfaceRaised: Color(0xFF242424),
    field: Color(0xFF1C1C1C),
    fieldFill: Color(0x0FFFFFFF),
    hairline: Color(0xFF2C2C2C),
    rowDivider: Color(0xFF262626),
    listDivider: Color(0x0FFFFFFF),
    sheet: Color(0xFF161616),
    textPrimary: Colors.white,
    textSecondary: Color(0xFFA3A3A3),
    textMuted: Color(0xFF8E8E8E),
    textTertiary: Color(0xFF6E6E6E),
    textDisabled: Color(0xFF5A5A5A),
    strokeDisabled: Color(0xFF333333),
    confirmed: Color(0xFF32B35A),
    confirmedFill: Color(0xFF0F2E19),
    warning: Color(0xFFE8A317),
    danger: Color(0xFFE5484D),
    glassFill: Color(0x14FFFFFF),
    glassStroke: Color(0x1FFFFFFF),
    outlineStroke: Color(0x59FFFFFF),
    pressHalo: Color(0x14FFFFFF),
    softFill: Color(0x06FFFFFF),
    softEdge: Color(0x14FFFFFF),
    softInset: Color(0x0DFFFFFF),
    inverse: Colors.white,
    onInverse: Colors.black,
    shadow: Color(0x80000000),
    frostChip: Color(0x40000000),
    markFill: Color(0xFF111111),
    groundRing: Color(0xFF0A0A0A),
    ground: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF171717), Color(0xFF0B0B0B), Colors.black],
    ),
    onboardingGround: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0, 0.4, 1],
      colors: [Color(0xFF121212), Color(0xFF080808), Colors.black],
    ),
  );

  static const light = FliqColors(
    brightness: Brightness.light,
    canvas: Colors.white,
    surface: Color(0xFFF2F2F2),
    // A step darker than the card, so round marks still read on the white ground.
    surfaceRaised: Color(0xFFE8E8E8),
    field: Color(0xFFF2F2F2),
    fieldFill: Color(0x0A000000),
    hairline: Color(0xFFE6E6E6),
    rowDivider: Color(0xFFE6E6E6),
    listDivider: Color(0x14000000),
    sheet: Colors.white,
    textPrimary: Color(0xFF0A0A0A),
    textSecondary: Color(0xFF6B6B6B),
    textMuted: Color(0xFF767676),
    textTertiary: Color(0xFF8A8A8A),
    textDisabled: Color(0xFFB0B0B0),
    strokeDisabled: Color(0xFFDADADA),
    confirmed: Color(0xFF1E8E4A),
    confirmedFill: Color(0xFFE3F4E8),
    warning: Color(0xFFB36B00),
    danger: Color(0xFFD62F35),
    glassFill: Color(0x0D000000),
    glassStroke: Color(0x1A000000),
    outlineStroke: Color(0x40000000),
    pressHalo: Color(0x0D000000),
    softFill: Color(0x08000000),
    softEdge: Color(0x14000000),
    softInset: Color(0x0A000000),
    inverse: Color(0xFF0A0A0A),
    onInverse: Colors.white,
    shadow: Color(0x26000000),
    frostChip: Color(0xB3FFFFFF),
    markFill: Color(0xFFF2F2F2),
    groundRing: Colors.white,
    ground: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.white, Color(0xFFFAFAFA), Color(0xFFF6F6F6)],
    ),
    onboardingGround: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0, 0.4, 1],
      colors: [Colors.white, Color(0xFFFAFAFA), Color(0xFFF6F6F6)],
    ),
  );

  @override
  FliqColors copyWith() => this;

  /// Appearance switches are instant, so there is nothing to blend: pick the nearer side.
  @override
  FliqColors lerp(FliqColors? other, double t) => other == null || t < 0.5 ? this : other;
}

extension FliqColorsContext on BuildContext {
  /// The colours for the current appearance. Falls back to dark, the original look.
  FliqColors get colors => Theme.of(this).extension<FliqColors>() ?? FliqColors.dark;
}
