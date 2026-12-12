import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    required this.leading,
    required this.onTap,
    this.onLongPress,
    this.subtitle,
    this.detail,
    this.trailing,
    this.showsDivider = true,
  });

  final String title;
  final Widget leading;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? subtitle;
  final Widget? detail;
  final Widget? trailing;
  final bool showsDivider;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          border: showsDivider ? const Border(bottom: BorderSide(color: Color(0x0FFFFFFF))) : null,
        ),
        child: Row(
          children: [
            SizedBox.square(dimension: 40, child: leading),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null || detail != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: DefaultTextStyle(
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: detail ?? Text(subtitle!),
                      ),
                    ),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class RoundMark extends StatelessWidget {
  const RoundMark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: IconTheme(
      data: const IconThemeData(size: 18, color: AppColors.textPrimary),
      child: child,
    ),
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 2),
    child: Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
        ),
        const Spacer(),
        ?trailing,
      ],
    ),
  );
}
