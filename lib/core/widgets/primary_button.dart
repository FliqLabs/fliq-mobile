import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final foreground = filled ? Colors.black : AppColors.textPrimary;
    return Opacity(
      opacity: enabled || isLoading ? 1 : 0.4,
      child: Material(
        color: filled ? Colors.white : AppColors.surfaceRaised,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            height: 54,
            child: Center(
              child: isLoading
                  ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: foreground))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[Icon(icon, size: 20, color: foreground), const SizedBox(width: 8)],
                        Text(
                          label,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: foreground),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
