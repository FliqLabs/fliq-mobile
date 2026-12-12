import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/add_money/domain/entities/bank_top_up.dart';
import 'package:fliq/features/add_money/domain/entities/kyc.dart';
import 'package:fliq/features/add_money/domain/entities/naira_amount.dart';
import 'package:fliq/features/add_money/domain/repositories/top_up_repository.dart';
import 'package:fliq/features/add_money/presentation/cubit/add_money_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _TopUps extends Mock implements TopUpRepository {}

void main() {
  final payBy = DateTime.utc(2026, 12, 12, 12, 30);
  final topUp = BankTopUp(
    id: 'top_1',
    naira: '10000.00',
    usd: '6.50',
    bankName: 'Test Bank',
    accountNumber: '0000000000',
    accountName: 'Test Account',
    payBy: payBy,
  );
  final kyc = Kyc(fullName: 'Ada Obi', birthDate: DateTime(1995), document: IdDocument.bvn, number: '00000000000');

  late _TopUps topUps;

  setUpAll(() => registerFallbackValue(kyc));

  setUp(() => topUps = _TopUps());

  AddMoneyCubit cubit() => AddMoneyCubit(topUps, pollEvery: const Duration(hours: 1));

  test('naira amounts stay within the limit', () {
    expect(NairaAmount.read('₦10,000'), 10000);
    expect(NairaAmount.isValid(50000), isTrue);
    expect(NairaAmount.isValid(50001), isFalse);
    expect(NairaAmount.problem(60000), isNotNull);
    expect(NairaAmount.isValid(0), isFalse);
  });

  test('kyc needs two names and eleven digits', () {
    expect(kyc.isComplete, isTrue);
    expect(
      Kyc(fullName: 'Ada', birthDate: DateTime(1995), document: IdDocument.nin, number: '00000000000').isComplete,
      isFalse,
    );
    expect(
      Kyc(fullName: 'Ada Obi', birthDate: DateTime(1995), document: IdDocument.nin, number: '123').isComplete,
      isFalse,
    );
  });

  test('reads top-up states from the server', () {
    expect(TopUpState.read('paid_in'), TopUpState.paidIn);
    expect(TopUpState.read(null), TopUpState.created);
    expect(TopUpState.delivered.isOpen, isFalse);
  });

  blocTest<AddMoneyCubit, AddMoneyState>(
    'asks for identity once, then shows the account to pay',
    setUp: () {
      when(() => topUps.create(10000, kyc: any(named: 'kyc'))).thenAnswer((invocation) async {
        final sent = invocation.namedArguments[#kyc];
        return sent == null
            ? const Err(ServerFailure('Add your details', status: 422, code: 'kyc_required'))
            : Ok(topUp);
      });
    },
    build: cubit,
    act: (cubit) async {
      cubit.amountChanged('10,000');
      await cubit.start();
      await cubit.submitIdentity(kyc);
    },
    expect: () => [
      const AddMoneyState(amount: '10000'),
      const AddMoneyState(amount: '10000', isBusy: true),
      const AddMoneyState(amount: '10000', stage: AddMoneyStage.identity),
      const AddMoneyState(amount: '10000', stage: AddMoneyStage.identity, isBusy: true),
      AddMoneyState(amount: '10000', stage: AddMoneyStage.paying, topUp: topUp),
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
