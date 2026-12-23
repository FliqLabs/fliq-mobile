import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'fliq_icon.dart';
import 'pressable.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 24, 2, 8),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.7,
        color: context.colors.textSecondary,
      ),
    ),
  );
}

/// A grouped card of rows on glass, with a divider under every row but the last, like the iPhone's `fliqGlass` cards.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: context.colors.glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.colors.glassStroke),
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          for (final (index, child) in children.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: index == children.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: context.colors.rowDivider)),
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
    this.iconColor,
    this.titleColor,
  });

  final String icon;
  final String title;
  final VoidCallback onTap;
  final String? value;
  final Widget? mark;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          FliqIcon(icon, size: 22, color: iconColor ?? context.colors.textPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 15, color: titleColor ?? context.colors.textPrimary)),
          ),
          if (mark != null) ...[mark!, const SizedBox(width: 12)],
          if (value != null) ...[
            Text(value!, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
            const SizedBox(width: 12),
          ],
          FliqIcon('chevron.right', size: 16, color: context.colors.textTertiary),
        ],
      ),
    ),
  );
}

/// A settings row that only shows a fact: optional icon, title with an optional detail, then the value.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.title, this.icon, this.detail, this.value, this.mark});

  final String? icon;
  final String title;
  final String? detail;
  final String? value;
  final Widget? mark;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          if (icon != null) ...[
            FliqIcon(icon!, size: 22, color: context.colors.textPrimary),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 15, color: context.colors.textPrimary)),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(detail!, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
                ],
              ],
            ),
          ),
          if (mark != null) ...[mark!, const SizedBox(width: 12)],
          if (value != null) Text(value!, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
        ],
      ),
    ),
  );
}
