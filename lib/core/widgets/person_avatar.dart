import 'package:flutter/material.dart';

import 'initials.dart';

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.photoUrl, this.size = 40});

  static const _palette = [
    Color(0xFF7158FF),
    Color(0xFF2F9E6A),
    Color(0xFFD9534F),
    Color(0xFFE8A317),
    Color(0xFF3A7BD5),
  ];

  final String name;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Initials(
      name: name,
      size: size,
      background: _palette[name.codeUnits.fold(0, (sum, unit) => sum + unit) % _palette.length],
      foreground: Colors.white,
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
