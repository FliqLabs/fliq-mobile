import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_type.dart';

class HeroAmount extends StatelessWidget {
  const HeroAmount({super.key, required this.symbol, required this.value, this.size = 64, this.color, this.trailing});

  final String symbol;
  final String value;
  final double size;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        symbol,
        style: TextStyle(fontSize: size * 0.47, fontWeight: FontWeight.w300, color: context.colors.textSecondary),
      ),
      const SizedBox(width: 4),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, maxLines: 1, style: AppType.hero(context, size).copyWith(color: color)),
        ),
      ),
      ?trailing,
    ],
  );
}
