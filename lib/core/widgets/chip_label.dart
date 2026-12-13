import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ChipLabel extends StatelessWidget {
  const ChipLabel({super.key, required this.text, this.icon, this.color = AppColors.textPrimary, this.working = false});

  final String text;
  final IconData? icon;
  final Color color;
  final bool working;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const ShapeDecoration(
        color: AppColors.glassFill,
        shape: StadiumBorder(side: BorderSide(color: AppColors.glassStroke)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (working)
            SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: color))
          else if (icon != null)
            Icon(icon, size: 16, color: color),
          if (working || icon != null) const SizedBox(width: 6),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: DefaultTextStyle.of(context).style
                .merge(TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
            child: Text(text, maxLines: 1),
          ),
        ],
      ),
    );
  }
}
