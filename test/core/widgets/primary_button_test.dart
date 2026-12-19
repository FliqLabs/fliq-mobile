import 'package:fliq/core/theme/app_colors.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/glass_surface.dart';
import 'package:fliq/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('the main action is tinted glass: dark in light mode with a white label', (tester) async {
    await tester.pumpWidget(_host(AppTheme.light, PrimaryButton(label: 'Add money', icon: 'plus', onPressed: () {})));
    final glass = tester.widget<GlassSurface>(find.byType(GlassSurface));
    expect(glass.tint, FliqColors.light.primaryGlass);
    expect(glass.tint.computeLuminance(), lessThan(0.1));
    expect(glass.outline, isNull);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.widget<Text>(find.text('Add money')).style?.color, FliqColors.light.onInverse);
    expect(tester.getSize(find.byType(PrimaryButton)).height, 54);
  });

  testWidgets('and bright glass in dark mode with a dark label', (tester) async {
    await tester.pumpWidget(_host(AppTheme.dark, PrimaryButton(label: 'Add money', onPressed: () {})));
    final glass = tester.widget<GlassSurface>(find.byType(GlassSurface));
    expect(glass.tint.computeLuminance(), greaterThan(0.5));
    expect(tester.widget<Text>(find.text('Add money')).style?.color, FliqColors.dark.onInverse);
  });

  testWidgets('the other action is clear glass with an outline', (tester) async {
    await tester.pumpWidget(_host(AppTheme.light, PrimaryButton(label: 'Send', filled: false, onPressed: () {})));
    final glass = tester.widget<GlassSurface>(find.byType(GlassSurface));
    expect(glass.tint, FliqColors.light.clearGlass);
    expect(glass.outline, isNotNull);
  });

  testWidgets("a button that can't be pressed is only its outline, with no blur", (tester) async {
    await tester.pumpWidget(_host(AppTheme.light, const PrimaryButton(label: 'Continue', onPressed: null)));
    expect(find.byType(GlassSurface), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('a press still lands', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(AppTheme.light, PrimaryButton(label: 'Send', onPressed: () => taps++)));
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
  });
}
