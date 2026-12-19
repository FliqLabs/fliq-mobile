import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:fliq/features/pay/domain/repositories/dollar_send_repository.dart';
import 'package:fliq/features/pay/presentation/cubit/pay_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Sends extends Mock implements DollarSendRepository {}

class _Balances extends Mock implements BalanceRepository {}

class _Stamper extends Mock implements PasskeyStamper {}

void main() {
  const payee = PersonPayee(handle: 'tobi', displayName: 'Tobi A.');
  const approval = Approval(body: '{}', rpId: 'fliq.cash', credentialIds: ['cred']);
  const draft = DollarSendDraft(
    sendId: 'sos_1',
    toName: 'Tobi A.',
    usd: '5.00',
    feeUsd: '0.00',
    receiveAmount: '5.00',
    receiveCurrency: 'USD',
    approval: approval,
  );

  late _Sends sends;
  late _Balances balances;
  late _Stamper stamper;

  setUpAll(() {
    registerFallbackValue(approval);
    registerFallbackValue(payee);
  });

  setUp(() {
    sends = _Sends();
    balances = _Balances();
    stamper = _Stamper();
    when(() => balances.balance()).thenAnswer((_) async => const Ok(DollarBalance(usd: '10.00', onTheWayUsd: '0.00')));
  });

  PayCubit cubit() => PayCubit(payee: payee, sends: sends, balances: balances, stamper: stamper);

  blocTest<PayCubit, PayState>(
    'cannot review more than the balance',
    build: cubit,
    act: (cubit) async {
      await cubit.loadBalance();
      cubit.amountChanged('12');
      await cubit.review();
    },
    expect: () => [
      const PayState(payee: payee, availableCents: 1000),
      const PayState(payee: payee, availableCents: 1000, amount: '12'),
    ],
    verify: (_) => verifyNever(() => sends.draft(any(), any())),
  );

  blocTest<PayCubit, PayState>(
    'drafts, stamps with the passkey, and finishes',
    setUp: () {
      when(() => sends.draft(payee, '5.00')).thenAnswer((_) async => const Ok(draft));
      when(() => stamper.stamp(approval)).thenAnswer((_) async => 'stamp');
      when(() => sends.approve('sos_1', 'stamp')).thenAnswer((_) async => const Ok(DollarSendState.sending));
    },
    build: cubit,
    seed: () => const PayState(payee: payee, amount: '5'),
    act: (cubit) async {
      await cubit.review();
      await cubit.approve();
    },
    expect: () => [
      const PayState(payee: payee, amount: '5', stage: PayStage.drafting),
      const PayState(payee: payee, amount: '5', stage: PayStage.reviewing, draft: draft),
      const PayState(payee: payee, amount: '5', stage: PayStage.approving, draft: draft),
      const PayState(
        payee: payee,
        amount: '5',
        stage: PayStage.finished,
        draft: draft,
        outcome: DollarSendState.sending,
      ),
    ],
  );

  blocTest<PayCubit, PayState>(
    'a cancelled passkey sends nothing and stays on review',
    setUp: () => when(() => stamper.stamp(any())).thenThrow(const PasskeyCancelled()),
    build: cubit,
    seed: () => const PayState(payee: payee, amount: '5', stage: PayStage.reviewing, draft: draft),
    act: (cubit) => cubit.approve(),
    expect: () => [
      const PayState(payee: payee, amount: '5', stage: PayStage.approving, draft: draft),
      const PayState(payee: payee, amount: '5', stage: PayStage.reviewing, draft: draft, error: 'Nothing was sent.'),
    ],
    verify: (_) => verifyNever(() => sends.approve(any(), any())),
  );

  blocTest<PayCubit, PayState>(
    'a refused draft goes back to the amount with the reason',
    setUp: () =>
        when(() => sends.draft(payee, '5.00'))
            .thenAnswer((_) async => const Err(ServerFailure('Over your daily limit.', status: 422))),
    build: cubit,
    seed: () => const PayState(payee: payee, amount: '5'),
    act: (cubit) => cubit.review(),
    skip: 1,
    expect: () => [const PayState(payee: payee, amount: '5', error: 'Over your daily limit.')],
  );

  test('a send over the daily limit is refused with what is left, and nothing moves', () async {
    const overLimit =
        r'This is over the daily limit you set ($500.00). You have $20.00 left for the next 24 hours. You can change your limit in Settings.';
    when(() => sends.draft(any(), any())).thenAnswer((_) async => const Ok(draft));
    when(() => stamper.stamp(any())).thenAnswer((_) async => 'stamp');
    when(() => sends.approve('sos_1', 'stamp'))
        .thenAnswer((_) async => const Err(ServerFailure(overLimit, status: 422, code: 'daily_limit')));
    final pay = cubit();
    await pay.loadBalance();
    pay.amountChanged('5');
    await pay.review();

    await pay.approve();

    expect(pay.state.stage, PayStage.reviewing);
    expect(pay.state.outcome, isNull);
    expect(pay.state.error, overLimit);
  });
}
