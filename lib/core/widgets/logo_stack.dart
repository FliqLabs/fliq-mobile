import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LogoStack extends StatelessWidget {
  const LogoStack({super.key, required this.assets, this.size = 16});

  final List<String> assets;
  final double size;

  @override
  Widget build(BuildContext context) {
    final step = size * 0.65;
    return SizedBox(
      width: size + step * (assets.length - 1) + 2,
      height: size + 2,
      child: Stack(
        children: [
          for (final (index, asset) in assets.indexed)
            Positioned(
              left: step * index,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.surfaceRaised),
                ),
                child: ClipOval(
                  child: Image.asset(asset, width: size, height: size, fit: BoxFit.cover),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
