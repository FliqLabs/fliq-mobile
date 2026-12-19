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
    decoration: ShapeDecoration(
      color: tint?.withValues(alpha: 0.25) ?? context.colors.glassFill,
      shape: radius == null
          ? StadiumBorder(side: BorderSide(color: context.colors.glassStroke))
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius!),
              side: BorderSide(color: context.colors.glassStroke),
            ),
    ),
    child: height == null ? child : Center(widthFactor: 1, child: child),
  );
}
