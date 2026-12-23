import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/fliq_icon.dart';
import 'package:fliq/core/widgets/fliq_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tabs = [
    FliqTab(label: 'Home', icon: _home),
    FliqTab(label: 'Earn', icon: _earn),
    FliqTab(label: 'Activity', icon: _activity),
  ];

  Future<void> show(WidgetTester tester, {required int selected, ValueChanged<int>? onSelect, bool compact = false}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Center(
              child: FliqTabBar(tabs: tabs, selected: selected, compact: compact, onSelect: onSelect ?? (_) {}),
            ),
          ),
        ),
      );

  testWidgets('is a compact capsule of icons with no words, as on the iPhone', (tester) async {
    await show(tester, selected: 0);

    expect(find.text('Home'), findsNothing);
    expect(find.text('Earn'), findsNothing);
    expect(find.text('Activity'), findsNothing);
    expect(find.byType(FliqIcon), findsNWidgets(3));
    expect(tester.getSize(find.byType(FliqTabBar)).height, FliqTabBar.height);
    // Three 54 point items, 2 points apart, inside 5 points of padding each side: a third of the system bar's width.
    expect(tester.getSize(find.byType(FliqTabBar)).width, 3 * FliqTabBar.itemWidth + 2 * 2 + 2 * 5);
    expect(FliqTabBar.height, 56);
    expect(FliqTabBar.reserve, 64);
  });

  testWidgets('each tab reads out its name and says which one is picked', (tester) async {
    await show(tester, selected: 1);

    for (final label in ['Home', 'Earn', 'Activity']) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Earn')),
      matchesSemantics(label: 'Earn', isButton: true, hasSelectedState: true, isSelected: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Home')),
      matchesSemantics(label: 'Home', isButton: true, hasSelectedState: true, isSelected: false, hasTapAction: true),
    );
  });

  testWidgets('tapping an icon picks its tab', (tester) async {
    int? picked;
    await show(tester, selected: 0, onSelect: (index) => picked = index);

    await tester.tap(find.bySemanticsLabel('Activity'));
    await tester.pump();

    expect(picked, 2);
  });

  testWidgets('the picked icon is in the ink colour and the others are quiet', (tester) async {
    await show(tester, selected: 0);

    final icons = tester.widgetList<FliqIcon>(find.byType(FliqIcon)).toList();
    expect(icons[0].color, isNot(icons[1].color));
    expect(icons[1].color, icons[2].color);
    expect(icons.every((icon) => icon.size == FliqTabBar.iconSize), isTrue);
  });

  testWidgets('shrinks whole while a list scrolls and grows back after', (tester) async {
    await show(tester, selected: 0, compact: true);
    await tester.pumpAndSettle();
    // The bar's own scale is the outermost; each icon has one of its own for the press.
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale).first).scale, FliqTabBar.compactScale);

    await show(tester, selected: 0);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale).first).scale, 1);
  });
}

Widget _home(Color color) => FliqIcon('house.fill', size: FliqTabBar.iconSize, color: color);
Widget _earn(Color color) => FliqIcon('chart.line.uptrend.xyaxis', size: FliqTabBar.iconSize, color: color);
Widget _activity(Color color) => FliqIcon('clock.arrow.circlepath', size: FliqTabBar.iconSize, color: color);
