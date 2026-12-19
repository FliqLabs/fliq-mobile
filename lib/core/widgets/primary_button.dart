import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'fliq_icon.dart';
import 'pressable.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.capsule = true,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool capsule;
  final String? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final dim = !enabled && !isLoading;
    final foreground = dim
        ? context.colors.textDisabled
        : (filled ? context.colors.onInverse : context.colors.textPrimary);
    final radius = BorderRadius.circular(capsule ? 27 : 14);
    final side = switch ((filled, dim)) {
      (_, true) => BorderSide(color: context.colors.strokeDisabled),
      (false, false) => BorderSide(color: context.colors.outlineStroke),
      (true, false) => BorderSide.none,
    };
    return Pressable(
      scale: 0.97,
      onTap: enabled ? onPressed : null,
      child: Container(
        height: 54,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: dim ? Colors.transparent : (filled ? context.colors.inverse : context.colors.glassFill),
          shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        ),
        child: isLoading
            ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: foreground))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[FliqIcon(icon!, size: 18, color: foreground), const SizedBox(width: 8)],
                  Text(
                    label,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: foreground),
                  ),
                ],
              ),
      ),
    );
  }
}
