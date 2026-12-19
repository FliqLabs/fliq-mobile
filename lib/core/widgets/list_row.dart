import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_type.dart';
import 'fliq_icon.dart';
import 'glass.dart';
import 'pressable.dart';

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
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        foregroundDecoration: showsDivider ? _InsetDivider(context.colors.listDivider) : null,
        child: Row(
          children: [
            SizedBox.square(dimension: 40, child: leading),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.title(context)),
                  if (subtitle != null || detail != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: DefaultTextStyle.merge(
                        style: AppType.detail(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: detail ?? Text(subtitle!),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? FliqIcon('chevron.right', size: 20, color: context.colors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _InsetDivider extends Decoration {
  const _InsetDivider(this.color);

  final Color color;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _InsetDividerPainter(color);
}

class _InsetDividerPainter extends BoxPainter {
  _InsetDividerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    canvas.drawRect(
      Rect.fromLTWH(offset.dx + 52, offset.dy + size.height - 1, size.width - 52, 1),
      Paint()..color = color,
    );
  }
}

class RoundMark extends StatelessWidget {
  const RoundMark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: IconTheme(
      data: IconThemeData(size: 18, color: context.colors.textPrimary),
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
        Text(title, style: AppType.header(context)),
        const Spacer(),
        ?trailing,
      ],
    ),
  );
}

class GlassPill extends StatelessWidget {
  const GlassPill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Glass(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
      ),
    ),
  );
}
