import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius, this.tint, this.padding, this.height, this.width});

  const Glass.circle({super.key, required this.child, this.tint, double? size})
    : radius = 999,
      padding = null,
      height = size,
      width = size;

  final Widget child;
  final double? radius;
  final Color? tint;
  final EdgeInsetsGeometry? padding;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: width,
    padding: padding,
    alignment: height == null ? null : Alignment.center,
    decoration: ShapeDecoration(
      color: tint?.withValues(alpha: 0.25) ?? AppColors.glassFill,
      shape: radius == null
          ? const StadiumBorder(side: BorderSide(color: AppColors.glassStroke))
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius!),
              side: const BorderSide(color: AppColors.glassStroke),
            ),
    ),
    child: child,
  );
}
