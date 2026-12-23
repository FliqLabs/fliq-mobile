import 'package:fliq/core/router/routes.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/add_money/presentation/widgets/add_money_choice.dart';
import 'package:fliq/features/add_money/presentation/widgets/send_box.dart';
import 'package:fliq/features/send/domain/repositories/people_repository.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:fliq/features/send/presentation/cubit/send_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recipients extends Mock implements RecipientsRepository {}

class _People extends Mock implements PeopleRepository {}

class _Finder extends Mock implements BankFinder {}

const _evm = '0x52908400098527886E0F7030069857D2E4169EE7';

void main() {
  testWidgets('a pasted wallet address offers Send to wallet, which opens the wallet send screen', (tester) async {
    MoneyPick? picked;
    final cubit = SendCubit(recipients: _Recipients(), people: _People(), finder: _Finder(), debounce: Duration.zero);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: SendBox(onPick: (pick) => picked = pick)),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('send.box')), _evm);
    await tester.pumpAndSettle();

    expect(find.text('Send to wallet'), findsOneWidget);
    expect(find.text("We can't read that"), findsNothing);
    await tester.tap(find.text('Send to wallet'));
    expect(picked?.route, Routes.walletSend);
    expect(picked?.extra, _evm);
  });

  testWidgets('To a wallet in the send card opens the wallet send screen, not Send', (tester) async {
    MoneyPick? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => picked = await showModalBottomSheet<MoneyPick>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const MoneyChoiceCard(choice: MoneyChoice.send, hasName: true),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('To a wallet'));
    await tester.pumpAndSettle();
    expect(picked?.route, Routes.walletSend);
  });
}
