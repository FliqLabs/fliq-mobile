import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/send/domain/entities/fliq_person.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/repositories/people_repository.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:fliq/features/send/presentation/cubit/send_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recipients extends Mock implements RecipientsRepository {}

class _People extends Mock implements PeopleRepository {}

class _Finder extends Mock implements BankFinder {}

void main() {
  const own = SavedBank(
    recipientId: 'rcp_1',
    accountName: 'ADA OBI',
    bankCode: '999992',
    bankName: 'OPay',
    last4: '1111',
    isOwn: true,
  );
  const saved = SavedBank(
    recipientId: 'rcp_2',
    accountName: 'TUNDE BELLO',
    bankCode: '999992',
    bankName: 'OPay',
    last4: '2222',
  );
  const kemi = FliqPerson(handle: 'kemi', displayName: 'Kemi Ade');

  late _Recipients recipients;
  late _People people;
  late _Finder finder;

  setUp(() {
    recipients = _Recipients();
    people = _People();
    finder = _Finder();
    when(() => recipients.savedBanks()).thenAnswer((_) async => const Ok([saved, own]));
    when(() => recipients.institutions())
        .thenAnswer((_) async => const Ok([Institution(code: '058', name: 'GTBank', logoKey: 'gtbank')]));
    when(() => people.recent()).thenAnswer((_) async => const Ok([kemi]));
  });

  SendCubit cubit() => SendCubit(recipients: recipients, people: people, finder: finder, debounce: Duration.zero);

  test('marking a saved account as yours unmarks the old one', () async {
    when(() => recipients.markOwn(any(), own: any(named: 'own'))).thenAnswer((_) async => const Ok(null));
    final send = cubit();
    await send.load();

    await send.makeOwn(saved);

    expect(send.state.ownBank?.recipientId, 'rcp_2');
    expect(send.state.otherBanks.map((bank) => bank.recipientId), ['rcp_1']);
    verify(() => recipients.markOwn('rcp_2', own: true)).called(1);
    verify(() => recipients.markOwn('rcp_1', own: false)).called(1);
  });

  test('a refused mark puts the list back', () async {
    when(() => recipients.markOwn('rcp_2', own: true))
        .thenAnswer((_) async => const Err(ServerFailure('Try again', status: 500)));
    final send = cubit();
    await send.load();

    await send.makeOwn(saved);

    expect(send.state.ownBank, own);
    expect(send.state.error, 'Try again');
    verifyNever(() => recipients.markOwn('rcp_1', own: false));
  });

  test('cash out names your own account, or says how to pick one', () {
    expect(const SendState(banks: [saved, own]).cashOutDetail, 'To your OPay · 1111');
    expect(const SendState(banks: [saved]).cashOutDetail, 'Pick which saved account is yours');
    expect(const SendState().cashOutDetail, 'Add your bank account first');
  });

  test('your own account is kept apart from saved ones', () async {
    final send = cubit();
    await send.load();

    expect(send.state.ownBank, own);
    expect(send.state.otherBanks, [saved]);
  });

  blocTest<SendCubit, SendState>(
    'typing part of a name shows people already paid, then whoever the server finds',
    setUp: () =>
        when(() => people.find('ke')).thenAnswer((_) async => const Ok([FliqPerson(handle: 'kemisola'), kemi])),
    build: cubit,
    act: (cubit) async {
      await cubit.load();
      await cubit.queryChanged('ke');
    },
    verify: (cubit) => expect(cubit.state.matchingPeople.map((person) => person.handle), ['kemi', 'kemisola']),
  );

  blocTest<SendCubit, SendState>(
    'falls back to the exact name when the people search is off',
    setUp: () {
      when(() => people.find('tobi')).thenAnswer((_) async => const Err(ServerFailure('Not found', status: 404)));
      when(() => people.lookup('tobi')).thenAnswer((_) async => const Ok(FliqPerson(handle: 'tobi')));
    },
    build: cubit,
    act: (cubit) => cubit.queryChanged('@tobi'),
    verify: (cubit) => expect(cubit.state.matchingPeople, [const FliqPerson(handle: 'tobi')]),
  );

  blocTest<SendCubit, SendState>(
    'a 10-digit number finds its bank and adds the logo',
    setUp: () => when(() => finder.find('0123456789', savedCodes: any(named: 'savedCodes'))).thenAnswer(
      (_) async =>
          const VerifiedAccount(bankCode: '058', number: '0123456789', accountName: 'ADA OBI', bankName: 'GTBank'),
    ),
    build: cubit,
    act: (cubit) async {
      await cubit.load();
      await cubit.queryChanged('0123456789');
    },
    verify: (cubit) {
      expect(cubit.state.bankSearch, BankSearch.found);
      expect(cubit.state.foundAccount?.logoKey, 'gtbank');
    },
  );
}
