import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_quote.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_rate.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:fliq/features/cash_out/domain/repositories/cash_out_repository.dart';
import 'package:fliq/features/cash_out/presentation/cubit/cash_out_cubit.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _CashOuts extends Mock implements CashOutRepository {}

class _Balances extends Mock implements BalanceRepository {}

class _Stamper extends Mock implements PasskeyStamper {}

void main() {
  const payee = BankPayee(recipientId: 'rcp_1', accountName: 'TUNDE BELLO', bankName: 'GTBank', last4: '1234');
  const approval = Approval(body: '{"a":1}', rpId: 'fliq.cash', credentialIds: ['cred']);
  const fresh = Approval(body: '{"a":2}', rpId: 'fliq.cash', credentialIds: ['cred']);
  const rate = CashOutRate(currency: 'NGN', perDollarE4: 14977160);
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
  final start = DateTime(2026, 12, 19, 10);

  late _CashOuts cashOuts;
  late _Balances balances;
  late _Stamper stamper;
  late DateTime now;
  late int keys;

  setUpAll(() {
    registerFallbackValue(approval);
    registerFallbackValue(const PasskeyProof('fallback'));
    registerFallbackValue(PayoutCountry.ng);
  });

  setUp(() {
    cashOuts = _CashOuts();
    balances = _Balances();
    stamper = _Stamper();
    now = start;
    keys = 0;
    when(() => balances.balance()).thenAnswer((_) async => const Ok(DollarBalance(usd: '50.00', onTheWayUsd: '0')));
    when(() => cashOuts.rate(any())).thenAnswer((_) async => const Ok(rate));
  });

  CashOutCubit cubit() => CashOutCubit(
    payee: payee,
    cashOuts: cashOuts,
    balances: balances,
    signer: PasskeySendSigner(stamper),
    tickEvery: const Duration(hours: 1),
    pollEvery: const Duration(hours: 1),
    clock: () => now,
    newKey: () => 'key-${++keys}',
  );

  void drafts(Result<CashOutQuote> result) => when(
    () => cashOuts.draft(
      recipientId: any(named: 'recipientId'),
      usd: any(named: 'usd'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenAnswer((_) async => result);

  group('amount', () {
    test('loads the balance and the rate, and estimates what lands in whole units', () async {
      final cash = cubit();
      await cash.load();
      cash.type('20');

      expect(cash.state.availableCents, 5000);
      expect(cash.state.estimateLocal, 29954);
      expect(cash.state.canContinue, isTrue);
      await cash.close();
    });

    test('switches to naira and back, carrying the amount at the rate', () async {
      final cash = cubit();
      await cash.load();
      cash
        ..type('20')
        ..switchUnit();
      expect(cash.state.unit, AmountUnit.local);
      expect(cash.state.amount, '29954');
      expect(cash.state.cents, 2000);

      cash.switchUnit();
      expect(cash.state.amount, '20');
      await cash.close();
    });

    test('naira typed in whole units only, and over the balance cannot continue', () async {
      final cash = cubit();
      await cash.load();
      cash
        ..switchUnit()
        ..type('1.5');
      expect(cash.state.amount, '');
      cash.type('100000');
      expect(cash.state.cents, 6677);
      expect(cash.state.isOverBalance, isTrue);
      expect(cash.state.canContinue, isFalse);
      await cash.close();
    });

    test('Max keeps back a little for the partner fee', () async {
      final cash = cubit();
      await cash.load();
      cash.useMax();
      expect(cash.state.amount, '49.75');
      await cash.close();
    });
  });

  group('quote', () {
    test('drafts with an idempotency key and opens Confirm with the rate held', () async {
      drafts(const Ok(quote));
      final cash = cubit();
      await cash.load();
      cash.type('20');
      await cash.quote();

      verify(() => cashOuts.draft(recipientId: 'rcp_1', usd: '20.00', idempotencyKey: 'key-1')).called(1);
      expect(cash.state.step, CashOutStep.confirm);
      expect(cash.state.secondsLeft, 120);
      expect(cash.state.canSend, isTrue);
      now = start.add(const Duration(seconds: 121));
      cash.tick();
      expect(cash.state.isExpired, isTrue);
      expect(cash.state.canSend, isFalse);
      await cash.close();
    });

    test('a dropped connection keeps the key, so asking again cannot open a second payout', () async {
      drafts(const Err(OfflineFailure()));
      final cash = cubit();
      await cash.load();
      cash.type('20');
      await cash.quote();
      await cash.quote();

      verify(() => cashOuts.draft(recipientId: 'rcp_1', usd: '20.00', idempotencyKey: 'key-1')).called(2);
      expect(cash.state.error, const OfflineFailure().message);
      await cash.close();
    });

    test('a refused draft gets a new key next time', () async {
      drafts(const Err(ServerFailure('No payout partner takes this.', status: 422, code: 'no_route')));
      final cash = cubit();
      await cash.load();
      cash.type('20');
      await cash.quote();
      await cash.quote();

      verify(() => cashOuts.draft(recipientId: 'rcp_1', usd: '20.00', idempotencyKey: 'key-1')).called(1);
      verify(() => cashOuts.draft(recipientId: 'rcp_1', usd: '20.00', idempotencyKey: 'key-2')).called(1);
      expect(cash.state.step, CashOutStep.amount);
      expect(cash.state.error, 'No payout partner takes this.');
      await cash.close();
    });

    test('Max that comes up short is brought down once', () async {
      when(
        () => cashOuts.draft(
          recipientId: 'rcp_1',
          usd: '49.75',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => const Err(ServerFailure('Short.', status: 422, code: 'insufficient_balance')));
      when(
        () => cashOuts.draft(
          recipientId: 'rcp_1',
          usd: '49.00',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => const Ok(quote));
      final cash = cubit();
      await cash.load();
      cash.useMax();
      await cash.quote();

      expect(cash.state.amount, '49');
      expect(cash.state.step, CashOutStep.confirm);
      await cash.close();
    });

    test('with fees over the balance, Confirm offers the most it can send', () async {
      const big = CashOutQuote(
        sendId: 'sos_2',
        cashOutId: 'coo_2',
        toName: 'TUNDE BELLO',
        usdCents: 5000,
        feeCents: 25,
        receiveHundredths: 7488580,
        currency: 'NGN',
        approval: approval,
      );
      drafts(const Ok(big));
      final cash = cubit();
      await cash.load();
      cash.type('50');
      await cash.quote();

      expect(cash.state.isOverBalanceWithFees, isTrue);
      expect(cash.state.mostWithFees, 4975);
      expect(cash.state.error, r'With fees, the most you can cash out is $49.75.');
      expect(cash.state.canSend, isFalse);
      await cash.close();
    });
  });

  group('send', () {
    Future<CashOutCubit> onConfirm() async {
      drafts(const Ok(quote));
      final cash = cubit();
      await cash.load();
      cash.type('20');
      await cash.quote();
      return cash;
    }

    test('a device approval and the passkey approval after it each get their own Idempotency-Key', () async {
      when(() => cashOuts.renew('sos_1')).thenAnswer((_) async => const Ok(fresh));
      when(() => cashOuts.approve('sos_1', const DeviceProof('device'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Err(ServerFailure('Set up this iPhone for sending again.', status: 409)));
      when(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Ok(DollarSendState.sending));
      when(() => cashOuts.cashOut('coo_1'))
          .thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.created)));
      drafts(const Ok(quote));
      final cash = CashOutCubit(
        payee: payee,
        cashOuts: cashOuts,
        balances: balances,
        signer: _DeviceThenPasskey(),
        tickEvery: const Duration(hours: 1),
        pollEvery: const Duration(hours: 1),
        clock: () => now,
        newKey: () => 'key-${++keys}',
      );
      await cash.load();
      cash.type('20');
      await cash.quote();
      now = start.add(const Duration(seconds: 20));

      await cash.send();

      verify(() => cashOuts.approve('sos_1', const DeviceProof('device'), idempotencyKey: 'key-2')).called(1);
      verify(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: 'key-3')).called(1);
      expect(cash.state.step, CashOutStep.tracking);
    });

    test('renews a stale request, stamps it, approves with a key and follows the payout until paid', () async {
      when(() => cashOuts.renew('sos_1')).thenAnswer((_) async => const Ok(fresh));
      when(() => stamper.stamp(fresh)).thenAnswer((_) async => 'stamp');
      when(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Ok(DollarSendState.sending));
      when(
        () => cashOuts.cashOut('coo_1'),
      ).thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.settled, reference: '000013261219')));
      final cash = await onConfirm();
      now = start.add(const Duration(seconds: 20));
      await cash.send();

      verify(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: 'key-2')).called(1);
      expect(cash.state.step, CashOutStep.tracking);
      expect(cash.state.cashOut?.phase, CashOutPhase.moving);

      await cash.poll();
      expect(cash.state.cashOut?.phase, CashOutPhase.paid);
      expect(cash.state.cashOut?.reference, '000013261219');
      await cash.poll();
      verify(() => cashOuts.cashOut('coo_1')).called(1);
      await cash.close();
    });

    test('a request just drafted is stamped as it is, without renewing', () async {
      when(() => stamper.stamp(approval)).thenAnswer((_) async => 'stamp');
      when(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Ok(DollarSendState.done));
      final cash = await onConfirm();
      await cash.send();

      verifyNever(() => cashOuts.renew(any()));
      expect(cash.state.step, CashOutStep.tracking);
      await cash.close();
    });

    test('a request already approved goes straight to following it, never approved twice', () async {
      when(() => cashOuts.renew('sos_1'))
          .thenAnswer((_) async => const Err(ServerFailure('Already approved.', status: 409)));
      final cash = await onConfirm();
      now = start.add(const Duration(seconds: 20));
      await cash.send();

      verifyNever(() => stamper.stamp(any()));
      verifyNever(() => cashOuts.approve(any(), any(), idempotencyKey: any(named: 'idempotencyKey')));
      expect(cash.state.step, CashOutStep.tracking);
      await cash.close();
    });

    test('a cancelled passkey moves nothing and stays on Confirm', () async {
      when(() => stamper.stamp(any())).thenThrow(const PasskeyCancelled());
      final cash = await onConfirm();
      await cash.send();

      verifyNever(() => cashOuts.approve(any(), any(), idempotencyKey: any(named: 'idempotencyKey')));
      expect(cash.state.step, CashOutStep.confirm);
      expect(cash.state.isSending, isFalse);
      expect(cash.state.error, isNull);
      await cash.close();
    });

    test('a send that failed says nothing moved and asks for a new quote', () async {
      when(() => stamper.stamp(any())).thenAnswer((_) async => 'stamp');
      when(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Ok(DollarSendState.failed));
      final cash = await onConfirm();
      await cash.send();

      expect(cash.state.step, CashOutStep.confirm);
      expect(cash.state.error, "It didn't go through. Nothing moved.");
      expect(cash.state.isExpired, isTrue);
      await cash.close();
    });

    test('a lost answer after approving never says nothing moved', () async {
      when(() => stamper.stamp(any())).thenAnswer((_) async => 'stamp');
      when(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Err(OfflineFailure()));
      final cash = await onConfirm();
      await cash.send();

      expect(cash.state.error, 'We lost the connection after you approved it. Check Activity before trying again.');
      expect(cash.state.step, CashOutStep.confirm);
      await cash.close();
    });

    test('a refund lands on Refunded, and trying again starts from the amount', () async {
      when(() => stamper.stamp(any())).thenAnswer((_) async => 'stamp');
      when(() => cashOuts.approve('sos_1', const PasskeyProof('stamp'), idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Ok(DollarSendState.sending));
      when(() => cashOuts.cashOut('coo_1'))
          .thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.refunded)));
      final cash = await onConfirm();
      await cash.send();
      await cash.poll();
      expect(cash.state.cashOut?.phase, CashOutPhase.refunded);

      cash.tryAgain();
      expect(cash.state.step, CashOutStep.amount);
      expect(cash.state.amount, '20');
      expect(cash.state.quote, isNull);
      await cash.close();
    });
  });
}

/// Signs with this phone's key first and, when the server refuses it, with the passkey, as DeviceSendSigner does.
final class _DeviceThenPasskey implements SendSigner {
  @override
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) async {
    final first = await submit(const DeviceProof('device'));
    return first is Err<T> ? submit(const PasskeyProof('stamp')) : first;
  }
}
