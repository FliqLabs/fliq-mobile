import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'pressable.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 24, 2, 8),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.7,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: [
          for (final (index, child) in children.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: index == children.length - 1
                    ? null
                    : const Border(bottom: BorderSide(color: AppColors.rowDivider)),
              ),
              child: child,
            ),
        ],
      ),
    ),
  );
}

class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.mark,
    this.iconColor = AppColors.textPrimary,
    this.titleColor = AppColors.textPrimary,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? value;
  final Widget? mark;
  final Color iconColor;
  final Color titleColor;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 15, color: titleColor)),
          ),
          if (mark != null) ...[mark!, const SizedBox(width: 8)],
          if (value != null) ...[
            Text(value!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(width: 8),
          ],
          const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textTertiary),
        ],
      ),
    ),
  );
}
