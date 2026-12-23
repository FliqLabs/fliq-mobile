import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/add_money/domain/entities/bank_top_up.dart';
import 'package:fliq/features/add_money/domain/repositories/top_up_repository.dart';
import 'package:fliq/features/add_money/presentation/cubit/add_money_cubit.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/identity/domain/entities/kyc.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _TopUps extends Mock implements TopUpRepository {}

class _Recipients extends Mock implements RecipientsRepository {}

class _Balances extends Mock implements BalanceRepository {}

void main() {
  final payBy = DateTime.utc(2026, 12, 12, 12, 30);
  final topUp = BankTopUp(
    id: 'top_1',
    naira: '10030.14',
    usd: '6.50',
    bankName: 'Test Bank',
    accountNumber: '0000000000',
    accountName: 'Test Account',
    payBy: payBy,
  );
  final kyc = Kyc(
    firstName: 'Ada',
    lastName: 'Obi',
    birthDate: DateTime(1995),
    document: IdDocument.bvn,
    number: '00000000000',
  );
  const own = SavedBank(
    recipientId: 'rcp_1',
    accountName: 'ADA OBI',
    bankCode: '058',
    bankName: 'GTBank',
    last4: '1234',
    isOwn: true,
  );

  late _TopUps topUps;

  setUpAll(() => registerFallbackValue(kyc));

  setUp(() => topUps = _TopUps());

  AddMoneyCubit cubit() => AddMoneyCubit(topUps, pollEvery: const Duration(hours: 1));

  test('amounts run from ₦2,000 to ₦5,000,000, with the iPhone words', () {
    expect(const AddMoneyState(amount: '1999').naira, isNull);
    expect(const AddMoneyState(amount: '1999').isUnderMinimum, isTrue);
    expect(const AddMoneyState(amount: '1999').buttonTitle, '₦2,000 at least');
    expect(const AddMoneyState(amount: '5000001').buttonTitle, '₦5,000,000 at most per top-up');
    expect(const AddMoneyState().buttonTitle, 'Enter an amount');
    expect(const AddMoneyState(amount: '5000').buttonTitle, 'Add your bank to continue');
    expect(const AddMoneyState(amount: '5000', ownBank: own).buttonTitle, 'Get bank details');
    expect(
      const AddMoneyState(amount: '5000', ownBank: own, needsIdentity: true).buttonTitle,
      'Verify, then add ₦5,000',
    );
    expect(AddMoneyState.quickAmounts, [10000, 50000, 200000, 1000000]);
  });

  test('says roughly what lands at the live rate', () {
    expect(const AddMoneyState().youGet, r'$0.00');
    expect(const AddMoneyState(amount: '5000').youGet, 'Checking the rate');
    expect(const AddMoneyState(amount: '15200', rate: 1520).youGet, r'About $10.00');
  });

  test('reads top-up states from the server', () {
    expect(TopUpState.read('paid_in'), TopUpState.paidIn);
    expect(TopUpState.read(null), TopUpState.created);
    expect(TopUpState.delivered.isOpen, isFalse);
  });

  test('load finds whether identity is needed, the bank refunds go to, and the rate', () async {
    final recipients = _Recipients();
    final balances = _Balances();
    when(() => topUps.kycStatus()).thenAnswer((_) async => const Ok(KycStatus.required));
    when(recipients.savedBanks).thenAnswer((_) async => const Ok([own]));
    when(balances.balance).thenAnswer(
      (_) async => const Ok(DollarBalance(usd: '1', onTheWayUsd: '0', nairaPerDollar: 1500)),
    );
    final add = AddMoneyCubit(topUps, recipients: recipients, balances: balances);
    await add.load();
    expect(add.state.needsIdentity, isTrue);
    expect(add.state.ownBank, own);
    expect(add.state.rate, 1500);
    await add.close();
  });

  blocTest<AddMoneyCubit, AddMoneyState>(
    'asks for identity when the partner does, then shows the account to pay',
    setUp: () {
      when(() => topUps.create(10000, kyc: any(named: 'kyc'))).thenAnswer((invocation) async {
        final sent = invocation.namedArguments[#kyc];
        return sent == null
            ? const Err(ServerFailure('Add your details', status: 422, code: 'kyc_required'))
            : Ok(topUp);
      });
    },
    build: cubit,
    seed: () => const AddMoneyState(ownBank: own),
    act: (cubit) async {
      cubit.amountChanged('10,000');
      await cubit.start();
      cubit.identityChanged(kyc);
      await cubit.confirmIdentity();
    },
    skip: 3,
    expect: () => [
      isA<AddMoneyState>().having((s) => s.stage, 'stage', AddMoneyStage.identity).having((s) => s.identity, 'id', kyc),
      isA<AddMoneyState>().having((s) => s.isBusy, 'busy', isTrue),
      isA<AddMoneyState>()
          .having((s) => s.stage, 'stage', AddMoneyStage.paying)
          .having((s) => s.topUp, 'topUp', topUp)
          .having((s) => s.needsIdentity, 'needsIdentity', isFalse)
          .having((s) => s.verifiedName, 'name', 'Ada Obi'),
    ],
  );

  blocTest<AddMoneyCubit, AddMoneyState>(
    'shows the server message and stays on the amount',
    setUp: () => when(
      () => topUps.create(10000, kyc: any(named: 'kyc')),
    ).thenAnswer((_) async => const Err(ServerFailure('Save your own bank account first, for refunds.', status: 422))),
    build: cubit,
    seed: () => const AddMoneyState(amount: '10000'),
    act: (cubit) => cubit.start(),
    expect: () => [
      const AddMoneyState(amount: '10000', isBusy: true),
      const AddMoneyState(amount: '10000', error: 'Save your own bank account first, for refunds.'),
    ],
  );

  blocTest<AddMoneyCubit, AddMoneyState>(
    'finishes when the top-up is delivered',
    setUp: () => when(() => topUps.status('top_1')).thenAnswer(
      (_) async => Ok(
        BankTopUp(
          id: 'top_1',
          naira: '10000.00',
          usd: '6.50',
          bankName: 'Test Bank',
          accountNumber: '0000000000',
          accountName: 'Test Account',
          payBy: payBy,
          state: TopUpState.delivered,
        ),
      ),
    ),
    build: cubit,
    seed: () => AddMoneyState(amount: '10000', stage: AddMoneyStage.paying, topUp: topUp),
    act: (cubit) => cubit.check(),
    expect: () => [
      isA<AddMoneyState>()
          .having((s) => s.stage, 'stage', AddMoneyStage.finished)
          .having((s) => s.topUp?.state, 'state', TopUpState.delivered),
    ],
  );
}
