import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';

/// The small "PLUS" mark that sits by the wordmark once someone is a member, as on the iPhone.
class PlusTag extends StatelessWidget {
  const PlusTag({super.key, this.size = 11});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Plus',
    excludeSemantics: true,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: size * 0.6, vertical: size * 0.3),
      decoration: const ShapeDecoration(color: AppColors.brand, shape: StadiumBorder()),
      child: Text(
        'PLUS',
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          height: 1.1,
          color: context.colors.onInverse,
        ),
      ),
    ),
  );
}

/// The fliq mark on a rounded tile with the plus sitting on its corner: the Plus sheet's tile and the Home card's art.
class PlusMark extends StatelessWidget {
  const PlusMark({super.key, this.size = 92, this.badge = 30, this.ring, this.glow = true});

  /// The Home card's smaller take: the mark in an inverse tile, the badge on the card's own colour.
  const PlusMark.card({super.key}) : size = 54, badge = 22, ring = null, glow = false;

  final double size;
  final double badge;

  /// The colour that cuts the badge out of what is behind it: the sheet unless given.
  final Color? ring;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = size * 26 / 92;
    final isCard = !glow;
    return ExcludeSemantics(
      child: SizedBox(
        width: size + badge / 2,
        height: size + badge / 2,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: isCard ? c.inverse : null,
                borderRadius: BorderRadius.circular(radius),
                border: isCard ? null : Border.all(color: c.wash(0.14)),
                boxShadow: glow
                    ? [
                        BoxShadow(
                          color: AppColors.brand.withValues(alpha: 0.35),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ]
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: isCard
                  ? Center(
                      child: Image.asset('assets/images/fliq_mark.png', width: size * 26 / 54, height: size * 26 / 54),
                    )
                  : Image.asset('assets/images/fliq_mark.png', fit: BoxFit.cover),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: isCard ? c.surfaceRaised : c.inverse,
                  shape: BoxShape.circle,
                  border: Border.all(color: ring ?? (isCard ? c.surface : c.sheet), width: isCard ? 2 : 3),
                ),
                child: FliqIcon('plus', size: badge / 2, color: isCard ? c.textPrimary : c.onInverse),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
