import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_quote.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_rate.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:fliq/features/cash_out/domain/repositories/cash_out_repository.dart';
import 'package:fliq/features/cash_out/domain/repositories/payout_accounts_repository.dart';
import 'package:fliq/features/cash_out/presentation/cubit/cash_out_cubit.dart';
import 'package:fliq/features/cash_out/presentation/cubit/new_account_cubit.dart';
import 'package:fliq/features/cash_out/presentation/screens/cash_out_screen.dart';
import 'package:fliq/features/cash_out/presentation/screens/new_account_screen.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _CashOuts extends Mock implements CashOutRepository {}

class _Balances extends Mock implements BalanceRepository {}

class _Stamper extends Mock implements PasskeyStamper {}

class _Accounts extends Mock implements PayoutAccountsRepository {}

void main() {
  const payee = BankPayee(
    recipientId: 'rcp_1',
    accountName: 'TUNDE BELLO',
    bankName: 'GTBank',
    last4: '1234',
    logoKey: 'gtbank',
  );
  const approval = Approval(body: '{}', rpId: 'fliq.cash', credentialIds: []);
  const quote = CashOutQuote(
    sendId: 'sos_1',
    cashOutId: 'coo_1',
    toName: 'TUNDE BELLO',
    usdCents: 2000,
    feeCents: 10,
    receiveHundredths: 2995432,
    currency: 'NGN',
    approval: approval,
  );

  late _CashOuts cashOuts;
  late _Stamper stamper;
  late CashOutCubit cash;

  setUpAll(() {
    registerFallbackValue(approval);
    registerFallbackValue(const PasskeyProof('fallback'));
    registerFallbackValue(PayoutCountry.ng);
  });

  setUp(() {
    cashOuts = _CashOuts();
    stamper = _Stamper();
    final balances = _Balances();
    when(() => balances.balance()).thenAnswer((_) async => const Ok(DollarBalance(usd: '50.00', onTheWayUsd: '0')));
    when(() => cashOuts.rate(any()))
        .thenAnswer((_) async => const Ok(CashOutRate(currency: 'NGN', perDollarE4: 14977160)));
    when(
      () => cashOuts.draft(
        recipientId: any(named: 'recipientId'),
        usd: any(named: 'usd'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => const Ok(quote));
    when(() => stamper.stamp(any())).thenAnswer((_) async => 'stamp');
    when(() => cashOuts.approve(any(), any(), idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Ok(DollarSendState.sending));
    cash = CashOutCubit(
      payee: payee,
      cashOuts: cashOuts,
      balances: balances,
      signer: PasskeySendSigner(stamper),
      tickEvery: const Duration(hours: 1),
      pollEvery: const Duration(hours: 1),
    );
  });

  tearDown(() => cash.close());

  Future<void> show(WidgetTester tester, Widget screen, [Future<void> Function()? drive]) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async => drive?.call());
    await tester.pumpWidget(
      BlocProvider<CashOutCubit>.value(
        value: cash,
        child: MaterialApp(theme: AppTheme.dark, home: screen),
      ),
    );
    await tester.pump();
  }

  testWidgets('the amount has its own screen, with what lands and the rate', (tester) async {
    await show(tester, const CashOutScreen(), () async {
      await cash.load();
      cash.type('20');
    });

    expect(find.text('Tunde Bello'), findsOneWidget);
    expect(find.text('You send'), findsOneWidget);
    expect(find.text('₦29,954'), findsOneWidget);
    expect(find.text(r'$1 = ₦1,497.71'), findsOneWidget);
    expect(find.text(r'In your balance $50.00'), findsOneWidget);
    expect(find.text('Max'), findsOneWidget);

    await tester.tap(find.text('They receive '));
    await tester.pump();
    expect(find.text('They receive'), findsOneWidget);
  });

  testWidgets('Confirm shows what lands, the rate after fees, the fee and the held rate', (tester) async {
    await show(tester, const CashOutScreen(), () async {
      await cash.load();
      cash.type('20');
      await cash.quote();
    });

    expect(find.text('Confirm'), findsOneWidget);
    expect(find.text('Tunde Bello gets'), findsOneWidget);
    expect(find.text(r'$20.00'), findsOneWidget);
    expect(find.text('Ending 1234'), findsOneWidget);
    expect(find.text(r'$1 = ₦1,497.71'), findsOneWidget);
    expect(find.text('₦149.77'), findsOneWidget);
    expect(find.text('Rate held for'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    expect(find.text('Slide to send ₦29,954'), findsOneWidget);
    expect(find.textContaining('Paycrest'), findsNothing);
  });

  testWidgets('after the passkey it follows the payout, then shows the bank reference', (tester) async {
    when(
      () => cashOuts.cashOut('coo_1'),
    ).thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.settled, reference: '000013261219')));
    await show(tester, const CashOutScreen(), () async {
      await cash.load();
      cash.type('20');
      await cash.quote();
      await cash.send();
    });
    expect(find.text('On its way to Tunde Bello'), findsOneWidget);

    await tester.runAsync(cash.poll);
    await tester.pump();
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text("landed in Tunde Bello's GTBank account"), findsOneWidget);
    expect(find.text('NIP session'), findsOneWidget);
    expect(find.text('000013261219'), findsOneWidget);

    await tester.tap(find.text('Not received yet?'));
    await tester.pumpAndSettle();
    expect(find.text('Give GTBank this NIP Session ID'), findsOneWidget);
  });

  testWidgets('a refund says the dollars are back, and offers a new quote', (tester) async {
    when(() => cashOuts.cashOut('coo_1'))
        .thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.refunded)));
    await show(tester, const CashOutScreen(), () async {
      await cash.load();
      cash.type('20');
      await cash.quote();
      await cash.send();
      await cash.poll();
    });

    expect(find.text('Refunded'), findsOneWidget);
    expect(find.textContaining('is back in your balance.'), findsOneWidget);
    expect(find.text('Keep it in my balance'), findsOneWidget);

    await tester.tap(find.text('Get a new quote'));
    await tester.pump();
    expect(find.text('You send'), findsOneWidget);
  });

  testWidgets('New account confirms the name with the bank before Continue', (tester) async {
    final accounts = _Accounts();
    when(() => accounts.institutions(any()))
        .thenAnswer((_) async => const Ok([Institution(code: '058', name: 'GTBank', logoKey: 'gtbank')]));
    when(
      () => accounts.verify(
        any(),
        bankCode: any(named: 'bankCode'),
        number: any(named: 'number'),
      ),
    ).thenAnswer(
      (_) async => const Ok(
        VerifiedAccount(bankCode: '058', number: '0123456789', accountName: 'TUNDE BELLO', bankName: 'GTBank'),
      ),
    );
    final entry = NewAccountCubit(accounts, pause: Duration.zero);
    addTearDown(entry.close);
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(entry.load);
    await tester.pumpWidget(
      BlocProvider<NewAccountCubit>.value(
        value: entry,
        child: MaterialApp(theme: AppTheme.dark, home: const NewAccountScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Nigeria'), findsOneWidget);
    expect(find.text('Kenya'), findsOneWidget);
    expect(find.text('GTBank'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '0123456789');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();

    expect(find.textContaining('TUNDE BELLO', findRichText: true), findsOneWidget);
    expect(entry.state.canContinue, isTrue);
  });
}
