import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import 'glass_surface.dart';
import 'pressable.dart';

/// One tab: its label (read out, never drawn) and the icon that draws it.
final class FliqTab {
  const FliqTab({required this.label, required this.icon});

  final String label;
  final Widget Function(Color color) icon;
}

/// The tab bar (23 Dec 2026), as on the iPhone: a small glass capsule of icons, with no words, so it takes a third of
/// the room the system bar did and the content underneath shows through. The picked icon sits in a soft pill.
class FliqTabBar extends StatelessWidget {
  const FliqTabBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
    this.compact = false,
  });

  static const height = 56.0;
  static const itemWidth = 54.0;
  static const itemHeight = 46.0;
  static const iconSize = 22.0;

  /// Room a tab root keeps clear above the bottom inset, the iPhone's `tabBarRoom`.
  static const reserve = 64.0;

  /// How far above the bottom inset the bar floats.
  static const lift = 6.0;

  /// How much the whole bar shrinks while a list scrolls.
  static const compactScale = 0.86;

  final List<FliqTab> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  /// While a list scrolls the whole bar shrinks a little, then grows back when the scroll settles.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedScale(
      scale: compact ? compactScale : 1,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(height / 2),
        tint: c.isDark ? const Color(0xCC1C1C1C) : const Color(0xD9FFFFFF),
        outline: c.glassStroke,
        blur: 18,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, tab) in tabs.indexed) ...[
                  if (index > 0) const SizedBox(width: 2),
                  _Item(
                    tab: tab,
                    isSelected: index == selected,
                    onTap: () {
                      if (index != selected) HapticFeedback.selectionClick();
                      onSelect(index);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.tab, required this.isSelected, required this.onTap});

  final FliqTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Pressable(
          scale: 0.92,
          onTap: onTap,
          child: SizedBox(
            width: FliqTabBar.itemWidth,
            height: FliqTabBar.itemHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedOpacity(
                  opacity: isSelected ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(color: c.wash(0.14), shape: const StadiumBorder()),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: FliqTabBar.iconSize,
                  child: tab.icon(isSelected ? c.textPrimary : c.textTertiary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
