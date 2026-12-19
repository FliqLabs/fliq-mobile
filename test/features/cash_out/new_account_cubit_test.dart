import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:fliq/features/cash_out/domain/repositories/payout_accounts_repository.dart';
import 'package:fliq/features/cash_out/presentation/cubit/new_account_cubit.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Accounts extends Mock implements PayoutAccountsRepository {}

void main() {
  const gtbank = Institution(code: '058', name: 'GTBank', logoKey: 'gtbank');
  const opay = Institution(code: '999992', name: 'OPay', logoKey: 'opay');
  const mpesa = Institution(code: 'paycrest:SAFAKEPC', name: 'M-Pesa', isMobileMoney: true);
  const tunde = VerifiedAccount(bankCode: '058', number: '0123456789', accountName: 'TUNDE BELLO', bankName: 'GTBank');

  late _Accounts accounts;

  setUpAll(() {
    registerFallbackValue(PayoutCountry.ng);
    registerFallbackValue(tunde);
  });

  setUp(() {
    accounts = _Accounts();
    when(() => accounts.institutions(PayoutCountry.ng)).thenAnswer((_) async => const Ok([gtbank, opay]));
    when(() => accounts.institutions(PayoutCountry.ke)).thenAnswer((_) async => const Ok([mpesa]));
  });

  NewAccountCubit cubit() => NewAccountCubit(accounts, pause: Duration.zero);

  test('a Nigerian number is checked with the picked bank on its tenth digit', () async {
    when(() => accounts.verify(PayoutCountry.ng, bankCode: '058', number: '0123456789'))
        .thenAnswer((_) async => const Ok(tunde));
    final entry = cubit();
    await entry.load();
    expect(entry.state.institution, gtbank);

    await entry.numberChanged('012345678');
    verifyNever(
      () => accounts.verify(
        any(),
        bankCode: any(named: 'bankCode'),
        number: any(named: 'number'),
      ),
    );
    await entry.numberChanged('0123456789');

    expect(entry.state.verified?.accountName, 'TUNDE BELLO');
    expect(entry.state.verified?.logoKey, 'gtbank');
    expect(entry.state.canContinue, isTrue);
    await entry.close();
  });

  test('an account no bank knows says so, and Continue stays off', () async {
    when(
      () => accounts.verify(
        any(),
        bankCode: any(named: 'bankCode'),
        number: any(named: 'number'),
      ),
    ).thenAnswer((_) async => const Err(ServerFailure('Not found', status: 404)));
    final entry = cubit();
    await entry.load();
    await entry.numberChanged('0123456789');

    expect(entry.state.error, "We couldn't confirm this account with GTBank.");
    expect(entry.state.canContinue, isFalse);
    await entry.close();
  });

  test('picking another bank checks the same number again', () async {
    when(() => accounts.verify(PayoutCountry.ng, bankCode: '058', number: '0123456789'))
        .thenAnswer((_) async => const Err(ServerFailure('Not found', status: 404)));
    when(() => accounts.verify(PayoutCountry.ng, bankCode: '999992', number: '0123456789')).thenAnswer(
      (_) async => const Ok(
        VerifiedAccount(bankCode: '999992', number: '0123456789', accountName: 'TUNDE BELLO', bankName: 'OPay'),
      ),
    );
    final entry = cubit();
    await entry.load();
    await entry.numberChanged('0123456789');
    await entry.pickInstitution(opay);

    expect(entry.state.verified?.bankName, 'OPay');
    await entry.close();
  });

  test('Kenya lists its own banks and mobile money, and a shorter number is checked after a pause', () async {
    when(() => accounts.verify(PayoutCountry.ke, bankCode: mpesa.code, number: '0712345678')).thenAnswer(
      (_) async => const Ok(
        VerifiedAccount(
          bankCode: 'paycrest:SAFAKEPC',
          number: '0712345678',
          accountName: 'WANJIRU K',
          bankName: 'M-Pesa',
        ),
      ),
    );
    final entry = cubit();
    await entry.load();
    await entry.numberChanged('0123');
    await entry.chooseCountry(PayoutCountry.ke);

    expect(entry.state.number, '');
    expect(entry.state.institution, mpesa);
    await entry.numberChanged('0712345678');
    expect(entry.state.verified?.accountName, 'WANJIRU K');
    await entry.close();
  });

  test('Continue saves the account and hands back who to pay, in its country', () async {
    when(
      () => accounts.verify(
        any(),
        bankCode: any(named: 'bankCode'),
        number: any(named: 'number'),
      ),
    ).thenAnswer((_) async => const Ok(tunde));
    when(() => accounts.save(PayoutCountry.ng, any())).thenAnswer(
      (_) async => const Ok(
        SavedBank(recipientId: 'rcp_9', accountName: 'TUNDE BELLO', bankCode: '058', bankName: 'GTBank', last4: '6789'),
      ),
    );
    final entry = cubit();
    await entry.load();
    await entry.numberChanged('0123456789');
    await entry.save();

    expect(entry.state.saved?.recipientId, 'rcp_9');
    expect(entry.state.saved?.last4, '6789');
    expect(entry.state.saved?.country, 'ng');
    expect(entry.state.saved?.logoKey, 'gtbank');
    await entry.close();
  });
}
