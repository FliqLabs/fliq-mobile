import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/deposit_source.dart';

/// The network's logo, or its first letter where fliq has no logo for it.
class ChainLogo extends StatelessWidget {
  const ChainLogo({super.key, required this.source, this.size = 22});

  final DepositSource source;
  final double size;

  @override
  Widget build(BuildContext context) {
    final logo = source.chainLogo;
    if (logo != null) {
      return ClipOval(
        child: Image.asset(logo, width: size, height: size, fit: BoxFit.cover),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
      child: Text(
        source.chain.substring(0, 1),
        style: TextStyle(fontSize: size * 0.45, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
      ),
    );
  }
}
