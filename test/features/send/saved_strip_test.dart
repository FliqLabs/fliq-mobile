import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/repositories/people_repository.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:fliq/features/send/presentation/cubit/send_cubit.dart';
import 'package:fliq/features/send/presentation/screens/send_screen.dart';
import 'package:fliq/features/send/presentation/widgets/saved_strip.dart';
import 'package:fliq/features/send/presentation/widgets/send_lists.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recipients extends Mock implements RecipientsRepository {}

class _People extends Mock implements PeopleRepository {}

class _Finder extends Mock implements BankFinder {}

SavedBank _bank(int n, String name, {bool own = false}) => SavedBank(
  recipientId: 'rcp_$n',
  accountName: name,
  bankCode: '058',
  bankName: 'GTBank',
  last4: '000$n',
  isOwn: own,
);

void main() {
  Future<void> show(WidgetTester tester, List<SavedBank> banks) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final recipients = _Recipients();
    final people = _People();
    when(() => recipients.savedBanks()).thenAnswer((_) async => Ok(banks));
    when(() => recipients.institutions()).thenAnswer((_) async => const Ok(<Institution>[]));
    when(() => people.recent()).thenAnswer((_) async => const Ok([]));
    final cubit = SendCubit(recipients: recipients, people: people, finder: _Finder(), debounce: Duration.zero);
    await cubit.load();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark, home: const SendScreen()),
      ),
    );
    await tester.pump();
  }

  testWidgets('three saved accounts or fewer stay as a list', (tester) async {
    await show(tester, [_bank(1, 'ADA OBI', own: true), _bank(2, 'TUNDE BELLO'), _bank(3, 'KEMI ADE')]);

    expect(find.byType(BankRow), findsNWidgets(3));
    expect(find.byType(SavedStrip), findsNothing);
    expect(find.text('Send to a new bank account'), findsOneWidget);
  });

  testWidgets('past three they become a sideways row of chips with New at the end', (tester) async {
    await show(tester, [
      _bank(1, 'ADA OBI', own: true),
      _bank(2, 'TUNDE BELLO'),
      _bank(3, 'KEMI ADE'),
      _bank(4, 'OYEYIPO EMMANUEL OLANREWAJU'),
    ]);

    expect(find.byType(BankRow), findsNothing);
    expect(find.byType(SavedStrip), findsOneWidget);
    expect(find.byType(SavedChip), findsNWidgets(5));
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Oyeyipo'), findsOneWidget);
    expect(find.text('New'), findsWidgets);
    expect(find.text('Send to a new bank account'), findsNothing);
    final strip = find.descendant(of: find.byType(SavedStrip), matching: find.byType(ListView));
    expect(tester.widget<ListView>(strip).scrollDirection, Axis.horizontal);
  });

  test('the first name is one chip wide', () {
    expect(savedRowLimit, 3);
    expect(SavedStrip.firstName('OYEYIPO EMMANUEL OLANREWAJU'), 'Oyeyipo');
    expect(SavedStrip.firstName('ada'), 'Ada');
  });
}
