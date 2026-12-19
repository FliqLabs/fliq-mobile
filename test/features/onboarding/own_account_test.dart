import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/onboarding/presentation/cubit/own_account_cubit.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recipients extends Mock implements RecipientsRepository {}

class _Finder extends Mock implements BankFinder {}

void main() {
  const account = VerifiedAccount(bankCode: '058', number: '0123456789', accountName: 'ADA OBI', bankName: 'GTBank');
  const saved = SavedBank(
    recipientId: 'rcp_1',
    accountName: 'ADA OBI',
    bankCode: '058',
    bankName: 'GTBank',
    last4: '6789',
  );

  late _Recipients recipients;
  late _Finder finder;

  setUpAll(() => registerFallbackValue(account));

  setUp(() {
    recipients = _Recipients();
    finder = _Finder();
  });

  OwnAccountCubit build() => OwnAccountCubit(recipients: recipients, finder: finder);

  test('continue stays off until the account is confirmed', () {
    expect(const OwnAccountState(number: '0123456789').canContinue, isFalse);
    expect(const OwnAccountState(verified: account).canContinue, isTrue);
    expect(const OwnAccountState(verified: account, isSaving: true).canContinue, isFalse);
  });

  blocTest<OwnAccountCubit, OwnAccountState>(
    'ten digits find the bank and confirm the name',
    setUp: () => when(() => finder.find('0123456789')).thenAnswer((_) async => account),
    build: build,
    act: (cubit) => cubit.numberChanged('012 345 6789'),
    expect: () => [
      const OwnAccountState(number: '0123456789'),
      const OwnAccountState(number: '0123456789', search: OwnAccountSearch.searching),
      const OwnAccountState(number: '0123456789', search: OwnAccountSearch.found, verified: account),
    ],
  );

  blocTest<OwnAccountCubit, OwnAccountState>(
    'a number no bank knows says so',
    setUp: () => when(() => finder.find('0000000000')).thenAnswer((_) async => null),
    build: build,
    act: (cubit) => cubit.numberChanged('0000000000'),
    skip: 2,
    expect: () => [const OwnAccountState(number: '0000000000', search: OwnAccountSearch.notFound)],
  );

  blocTest<OwnAccountCubit, OwnAccountState>(
    'fewer digits do not search',
    build: build,
    act: (cubit) => cubit.numberChanged('01234'),
    expect: () => [const OwnAccountState(number: '01234')],
    verify: (_) => verifyNever(() => finder.find(any())),
  );

  blocTest<OwnAccountCubit, OwnAccountState>(
    'saving marks the account as your own',
    setUp: () {
      when(() => recipients.save(account)).thenAnswer((_) async => const Ok(saved));
      when(() => recipients.markOwn('rcp_1', own: true)).thenAnswer((_) async => const Ok(null));
    },
    build: build,
    seed: () => const OwnAccountState(number: '0123456789', search: OwnAccountSearch.found, verified: account),
    act: (cubit) => cubit.save(),
    skip: 1,
    expect: () => [
      const OwnAccountState(number: '0123456789', search: OwnAccountSearch.found, verified: account, isDone: true),
    ],
    verify: (_) => verify(() => recipients.markOwn('rcp_1', own: true)).called(1),
  );

  blocTest<OwnAccountCubit, OwnAccountState>(
    'a failed save shows why and stays',
    setUp: () => when(() => recipients.save(account)).thenAnswer((_) async => const Err(OfflineFailure())),
    build: build,
    seed: () => const OwnAccountState(verified: account),
    act: (cubit) => cubit.save(),
    skip: 1,
    expect: () => [OwnAccountState(verified: account, error: const OfflineFailure().message)],
  );
}
