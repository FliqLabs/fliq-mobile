import 'package:flutter/material.dart';

abstract final class AppColors {
  static const surface = Color(0xFF1A1A1A);
  static const surfaceRaised = Color(0xFF242424);
  static const field = Color(0xFF1C1C1C);
  static const fieldFill = Color(0x0FFFFFFF);
  static const hairline = Color(0xFF2C2C2C);
  static const rowDivider = Color(0xFF262626);
  static const listDivider = Color(0x0FFFFFFF);
  static const sheet = Color(0xFF161616);

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFFA3A3A3);
  static const textMuted = Color(0xFF8E8E8E);
  static const textTertiary = Color(0xFF6E6E6E);
  static const textDisabled = Color(0xFF5A5A5A);
  static const strokeDisabled = Color(0xFF333333);

  static const confirmed = Color(0xFF32B35A);
  static const warning = Color(0xFFE8A317);
  static const danger = Color(0xFFE5484D);
  static const brand = Color(0xFF7158FF);
  static const brandGlow = Color(0xFF5A50FF);

  static const glassFill = Color(0x14FFFFFF);
  static const glassStroke = Color(0x1FFFFFFF);
  static const outlineStroke = Color(0x59FFFFFF);
  static const pressHalo = Color(0x14FFFFFF);

  static const avatarTints = [
    Color(0xFFF2A36B),
    Color(0xFF8FB4FF),
    Color(0xFF6FD3A8),
    Color(0xFFC9A6FF),
    Color(0xFFF28B9B),
    Color(0xFFE8D27A),
  ];

  static const ground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF171717), Color(0xFF0B0B0B), Colors.black],
  );

  static const onboardingGround = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.4, 1],
    colors: [Color(0xFF121212), Color(0xFF080808), Colors.black],
  );

  static const brandGradient = RadialGradient(colors: [Color(0xFFD2C4FF), Color(0xFF7158FF), Color(0xFF1E2CFF)]);
}
