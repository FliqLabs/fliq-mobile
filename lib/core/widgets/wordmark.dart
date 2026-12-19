import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.02 * size,
      color: context.colors.textPrimary,
      height: 1,
    );
    final dot = size * 0.27;
    return Semantics(
      label: 'fliq',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text('fl', style: style),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Text('ı', style: style),
              Positioned(
                top: size * 0.04,
                child: Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppColors.brandGlow.withValues(alpha: 0.55), blurRadius: 7)],
                  ),
                ),
              ),
            ],
          ),
          Text('q', style: style),
        ],
      ),
    );
  }
}
