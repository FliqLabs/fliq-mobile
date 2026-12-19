import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';

class ArrivalBanner extends StatelessWidget {
  const ArrivalBanner({super.key, required this.usd});

  final double? usd;

  @override
  Widget build(BuildContext context) {
    final amount = usd;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween(
          begin: const Offset(0, -1.5),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: amount == null
          ? const SizedBox.shrink()
          : Container(
              key: ValueKey(amount),
              height: 44,
              padding: const EdgeInsets.only(left: 10, right: 16),
              decoration: ShapeDecoration(
                color: context.colors.surfaceRaised,
                shape: StadiumBorder(side: BorderSide(color: context.colors.glassStroke)),
                shadows: [const BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 6))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(color: context.colors.confirmed, shape: BoxShape.circle),
                    child: FliqIcon('checkmark', size: 14, color: context.colors.canvas),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${Money.dollars(amount.toStringAsFixed(2))} arrived',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                  ),
                ],
              ),
            ),
    );
  }
}
