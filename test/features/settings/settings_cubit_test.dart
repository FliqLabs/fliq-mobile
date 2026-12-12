import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:fliq/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recipients extends Mock implements RecipientsRepository {}

class _Finder extends Mock implements BankFinder {}

void main() {
  const saved = SavedBank(
    recipientId: 'rcp_2',
    accountName: 'TUNDE BELLO',
    bankCode: '058',
    bankName: 'GTBank',
    last4: '2222',
  );
  const found = VerifiedAccount(bankCode: '058', number: '0000000001', accountName: 'ADA OBI', bankName: 'GTBank');
  const added = SavedBank(
    recipientId: 'rcp_3',
    accountName: 'ADA OBI',
    bankCode: '058',
    bankName: 'GTBank',
    last4: '0001',
  );

  late _Recipients recipients;
  late _Finder finder;

  setUpAll(() => registerFallbackValue(found));

  setUp(() {
    recipients = _Recipients();
    finder = _Finder();
    when(() => recipients.savedBanks()).thenAnswer((_) async => const Ok([saved]));
    when(() => recipients.markOwn(any(), own: any(named: 'own'))).thenAnswer((_) async => const Ok(null));
  });

  SettingsCubit cubit() => SettingsCubit(recipients: recipients, finder: finder);

  test('removing an account takes it off the list', () async {
    when(() => recipients.remove('rcp_2')).thenAnswer((_) async => const Ok(null));
    final settings = cubit();
    await settings.load();

    await settings.remove(saved);

    expect(settings.state.banks, isEmpty);
  });

  test('a refused removal puts it back', () async {
    when(() => recipients.remove('rcp_2')).thenAnswer((_) async => const Err(ServerFailure('Try again', status: 500)));
    final settings = cubit();
    await settings.load();

    await settings.remove(saved);

    expect(settings.state.banks, [saved]);
    expect(settings.state.error, 'Try again');
  });

  test('a new account is found by its number, saved, and becomes yours when you have none', () async {
    when(() => finder.find('0000000001', savedCodes: any(named: 'savedCodes'))).thenAnswer((_) async => found);
    when(() => recipients.save(found)).thenAnswer((_) async => const Ok(added));
    final settings = cubit();
    await settings.load();

    await settings.numberChanged('000 000 0001');
    expect(settings.state.search, AccountSearch.found);

    await settings.saveFound();

    expect(settings.state.ownBank?.recipientId, 'rcp_3');
    expect(settings.state.number, isEmpty);
    verify(() => recipients.markOwn('rcp_3', own: true)).called(1);
  });

  test('a short number does not search', () async {
    final settings = cubit();
    await settings.numberChanged('12345');

    expect(settings.state.search, AccountSearch.idle);
    verifyNever(() => finder.find(any(), savedCodes: any(named: 'savedCodes')));
  });
}
