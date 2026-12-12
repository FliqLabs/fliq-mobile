import 'package:flutter/material.dart';

abstract final class AppColors {
  static const surface = Color(0xFF1A1A1A);
  static const surfaceRaised = Color(0xFF242424);
  static const field = Color(0xFF1C1C1C);
  static const hairline = Color(0xFF2C2C2C);
  static const sheet = Color(0xFF161616);

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFFA3A3A3);
  static const textTertiary = Color(0xFF6E6E6E);
  static const textDisabled = Color(0xFF5A5A5A);

  static const confirmed = Color(0xFF32B35A);
  static const warning = Color(0xFFE8A317);
  static const danger = Color(0xFFE5484D);
  static const brand = Color(0xFF7158FF);

  static const ground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF171717), Color(0xFF0B0B0B), Colors.black],
  );
}
