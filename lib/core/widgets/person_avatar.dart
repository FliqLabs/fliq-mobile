import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'initials.dart';

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.photoUrl, this.size = 44});

  final String name;
  final String? photoUrl;
  final double size;

  static Color tint(String name) =>
      AppColors.avatarTints[name.runes.fold(0, (sum, rune) => sum + rune) % AppColors.avatarTints.length];

  @override
  Widget build(BuildContext context) {
    final color = tint(name);
    final fallback = Initials(
      name: name,
      size: size,
      background: Color.alphaBlend(color.withValues(alpha: 0.16), context.colors.surfaceRaised),
      // The tint itself is too pale for letters on a light ground, so light deepens it.
      foreground: context.colors.isDark ? color : Color.lerp(color, Colors.black, 0.4)!,
      scale: 0.34,
      weight: FontWeight.w600,
    );
    if (photoUrl == null) return fallback;
    return ClipOval(
      child: Image.network(
        photoUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
