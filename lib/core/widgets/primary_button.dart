import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'fliq_icon.dart';
import 'glass_surface.dart';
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
    final content = SizedBox(
      height: 54,
      width: double.infinity,
      child: Center(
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
    final c = context.colors;
    return Pressable(
      scale: 0.97,
      onTap: enabled ? onPressed : null,
      // Glass as on the iPhone: tinted for the main action (dark in light mode, bright in dark), clear with an outline
      // for the other. A button that can't be pressed is just its outline.
      child: dim
          ? DecoratedBox(
              decoration: ShapeDecoration(
                shape: RoundedRectangleBorder(borderRadius: radius, side: side),
              ),
              child: content,
            )
          : GlassSurface(
              borderRadius: radius,
              tint: filled ? c.primaryGlass : c.clearGlass,
              outline: filled ? null : c.wash(0.35),
              highlight: filled ? (c.isDark ? 0.35 : 0.22) : 0.3,
              child: content,
            ),
    );
  }
}
