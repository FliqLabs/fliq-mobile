import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/amount_keypad.dart';
import 'package:fliq/features/add_money/domain/repositories/top_up_repository.dart';
import 'package:fliq/features/add_money/presentation/cubit/add_money_cubit.dart';
import 'package:fliq/features/add_money/presentation/screens/add_money_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _TopUps extends Mock implements TopUpRepository {}

void main() {
  /// A 6.1 inch phone (the iPhone 16's points) and a narrower Android, both with a status bar and gesture bar.
  const phones = {'6.1 inch': Size(393, 852), 'narrow Android': Size(360, 780)};

  for (final MapEntry(key: name, value: size) in phones.entries) {
    testWidgets('on a $name screen the naira step keeps its title under Back and the whole keypad on screen', (
      tester,
    ) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 36 * 3, bottom: 24 * 3);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        BlocProvider(
          create: (_) => AddMoneyCubit(_TopUps()),
          child: MaterialApp(theme: AppTheme.dark, home: const AddMoneyScreen()),
        ),
      );
      await tester.pump();

      // Nothing overflowed.
      expect(tester.takeException(), isNull);

      expect(find.text('Add money by bank transfer'), findsOneWidget);
      expect(find.text('Amount in naira'), findsOneWidget);
      final keypad = tester.getRect(find.byType(AmountKeypad));
      expect(keypad.bottom, lessThanOrEqualTo(size.height - 24), reason: 'the keypad sits above the gesture bar');
      // Every key is there to tap: the bottom row has not left the screen.
      final zero = find.descendant(of: find.byType(AmountKeypad), matching: find.text('0'));
      expect(zero, findsOneWidget);
      expect(tester.getRect(zero).bottom, lessThan(size.height - 24));
      // The title starts under the toolbar row, not beneath Back.
      final title = tester.getRect(find.text('Add money · Nigeria'));
      expect(title.top, greaterThanOrEqualTo(36 + kToolbarHeight));
    });
  }
}
