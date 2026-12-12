import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'pressable.dart';

class SheetRow extends StatelessWidget {
  const SheetRow({
    super.key,
    required this.title,
    required this.detail,
    required this.mark,
    required this.onTap,
    this.trailing,
  });

  final String title;
  final String detail;
  final Widget mark;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox.square(dimension: 44, child: Center(child: mark)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(detail, maxLines: 2, style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ?trailing,
          const Icon(Icons.chevron_right_rounded, size: 22, color: AppColors.textTertiary),
        ],
      ),
    ),
  );
}

class SheetDivider extends StatelessWidget {
  const SheetDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, margin: const EdgeInsets.only(left: 76), color: AppColors.listDivider);
}
