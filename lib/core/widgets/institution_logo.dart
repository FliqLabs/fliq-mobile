import 'package:flutter/material.dart';

import 'initials.dart';

class InstitutionLogo extends StatelessWidget {
  const InstitutionLogo({super.key, required this.name, this.logoKey, this.size = 40});

  final String name;
  final String? logoKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Initials(name: name, size: size, background: Colors.white, foreground: Colors.black);
    return ClipOval(
      child: logoKey == null
          ? fallback
          : Image.asset(
              'assets/logos/banks/$logoKey.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
