import 'package:fliq/core/theme/app_colors.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/theme/appearance.dart';
import 'package:fliq/core/widgets/primary_button.dart';
import 'package:fliq/features/settings/presentation/widgets/appearance_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(AppearanceCubit cubit, Widget home) => BlocProvider.value(
  value: cubit,
  child: BlocBuilder<AppearanceCubit, Appearance>(
    builder: (_, appearance) => MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: appearance.themeMode,
      themeAnimationDuration: Duration.zero,
      home: Scaffold(body: home),
    ),
  ),
);

void main() {
  group('AppearanceCubit', () {
    test('starts on System when nothing was chosen', () async {
      final cubit = AppearanceCubit(MemoryAppearanceStore());
      expect(cubit.state, Appearance.system);
      await cubit.load();
      expect(cubit.state, Appearance.system);
    });

    test('remembers the choice for next time', () async {
      final store = MemoryAppearanceStore();
      await AppearanceCubit(store).choose(Appearance.light);
      expect(store.value, 'light');

      final reopened = AppearanceCubit(store);
      await reopened.load();
      expect(reopened.state, Appearance.light);
    });

    test('an unknown saved value falls back to System', () async {
      final cubit = AppearanceCubit(MemoryAppearanceStore('sepia'));
      await cubit.load();
      expect(cubit.state, Appearance.system);
    });

    test('maps to the theme mode', () {
      expect(Appearance.system.themeMode, ThemeMode.system);
      expect(Appearance.light.themeMode, ThemeMode.light);
      expect(Appearance.dark.themeMode, ThemeMode.dark);
    });
  });

  group('themes', () {
    test('dark keeps the original fliq colours', () {
      final theme = AppTheme.dark;
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, Colors.black);
      expect(theme.extension<FliqColors>(), same(FliqColors.dark));
      expect(FliqColors.dark.textPrimary, Colors.white);
      expect(FliqColors.dark.surface, const Color(0xFF1A1A1A));
    });

    test('light mirrors every token on a white ground', () {
      final theme = AppTheme.light;
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, Colors.white);
      expect(theme.extension<FliqColors>(), same(FliqColors.light));
      expect(FliqColors.light.textPrimary, const Color(0xFF0A0A0A));
      expect(FliqColors.light.ground.colors, [Colors.white, const Color(0xFFFAFAFA), const Color(0xFFF6F6F6)]);
    });

    test('status and navigation bar icons follow the theme', () {
      expect(AppTheme.overlayFor(FliqColors.dark).statusBarIconBrightness, Brightness.light);
      expect(AppTheme.overlayFor(FliqColors.light).statusBarIconBrightness, Brightness.dark);
      expect(AppTheme.overlayFor(FliqColors.light).systemNavigationBarIconBrightness, Brightness.dark);
      expect(AppTheme.dark.appBarTheme.systemOverlayStyle, isA<SystemUiOverlayStyle>());
    });

    for (final (name, theme, colors) in [
      ('dark', AppTheme.dark, FliqColors.dark),
      ('light', AppTheme.light, FliqColors.light),
    ]) {
      testWidgets('the $name theme builds a screen with its colours', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(body: PrimaryButton(label: 'Send', onPressed: () {})),
          ),
        );
        final text = tester.widget<Text>(find.text('Send'));
        expect(text.style?.color, colors.onInverse);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('Settings shows System picked first, and a new choice applies at once and is saved', (tester) async {
    final store = MemoryAppearanceStore();
    final cubit = AppearanceCubit(store);
    await cubit.load();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(_app(cubit, const AppearanceSettings()));

    expect(find.text('APPEARANCE'), findsOneWidget);
    expect(find.text('Match your phone'), findsOneWidget);
    bool picked(String name) => tester
        .widget<Semantics>(
          find.descendant(of: find.byKey(ValueKey('appearance-$name')), matching: find.byType(Semantics)).first,
        )
        .properties
        .selected!;
    expect(picked('system'), isTrue);
    expect(Theme.of(tester.element(find.text('Light'))).brightness, Brightness.dark);

    await tester.tap(find.text('Light'));
    await tester.pump();

    expect(picked('light'), isTrue);
    expect(picked('system'), isFalse);
    expect(Theme.of(tester.element(find.text('Light'))).brightness, Brightness.light);
    expect(store.value, 'light');

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(Theme.of(tester.element(find.text('Dark'))).brightness, Brightness.dark);
    expect(store.value, 'dark');
  });
}
