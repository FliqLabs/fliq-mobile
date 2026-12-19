import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// One tab: its label and the icon that draws it.
final class FliqTab {
  const FliqTab({required this.label, required this.icon});

  final String label;
  final Widget Function(Color color) icon;
}

/// The floating tab bar, like the iPhone's: a short glass capsule above the bottom edge, the picked tab sitting in a
/// soft pill that slides across. Blur, tint and a hairline edge keep it cheap to draw.
class FliqTabBar extends StatelessWidget {
  const FliqTabBar({super.key, required this.tabs, required this.selected, required this.onSelect});

  static const height = 62.0;
  static const width = 268.0;

  /// Room the bar takes above the bottom inset, for screens to keep clear.
  static const reserve = height + 12.0;

  final List<FliqTab> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(height / 2),
      side: BorderSide(color: c.isDark ? const Color(0x1FFFFFFF) : const Color(0x0F000000)),
    );
    return Container(
      width: width,
      height: height,
      decoration: ShapeDecoration(
        shape: shape,
        shadows: [
          BoxShadow(
            color: c.isDark ? const Color(0x59000000) : const Color(0x0F000000),
            blurRadius: 14,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: shape,
              color: c.isDark ? const Color(0xCC1C1C1C) : const Color(0xD9FFFFFF),
            ),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: LayoutBuilder(
                builder: (context, box) {
                  final each = box.maxWidth / tabs.length;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutBack,
                        left: each * selected,
                        top: 0,
                        bottom: 0,
                        width: each,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: c.isDark ? const Color(0xFF2E2E2E) : const Color(0xFFEDEDED),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final (index, tab) in tabs.indexed)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: index == selected,
                                label: tab.label,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    if (index != selected) HapticFeedback.selectionClick();
                                    onSelect(index);
                                  },
                                  child: ExcludeSemantics(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox.square(dimension: 26, child: tab.icon(c.textPrimary)),
                                          const SizedBox(height: 2),
                                          Text(
                                            tab.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: c.textPrimary,
                                              height: 1.1,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Earn tab's mark: a line rising across two axes, as on the iPhone.
class EarnTabIcon extends StatelessWidget {
  const EarnTabIcon({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _EarnIcon(color));
}

class _EarnIcon extends CustomPainter {
  _EarnIcon(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        Path()
          ..moveTo(3 * s, 3.5 * s)
          ..lineTo(3 * s, 20.5 * s)
          ..lineTo(21 * s, 20.5 * s),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(6 * s, 16 * s)
          ..lineTo(10.5 * s, 10.5 * s)
          ..lineTo(14 * s, 13.5 * s)
          ..lineTo(20 * s, 6.5 * s),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(15.5 * s, 6 * s)
          ..lineTo(20.5 * s, 6 * s)
          ..lineTo(20.5 * s, 11 * s),
        paint,
      );
  }

  @override
  bool shouldRepaint(_EarnIcon old) => old.color != color;
}
