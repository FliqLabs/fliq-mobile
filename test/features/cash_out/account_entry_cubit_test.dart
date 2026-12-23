import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:fliq/features/cash_out/domain/repositories/payout_accounts_repository.dart';
import 'package:fliq/features/cash_out/presentation/cubit/account_entry_cubit.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/send_method.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/services/account_guess.dart';
import 'package:flutter_test/flutter_test.dart';

const _opay = Institution(code: '999992', name: 'OPay', logoKey: 'opay');
const _moniepoint = Institution(code: '090405', name: 'Moniepoint', logoKey: 'moniepoint');
const _palmpay = Institution(code: '100033', name: 'PalmPay', logoKey: 'palmpay');
const _gtbank = Institution(code: '058', name: 'GTBank', logoKey: 'gtbank');
const _mpesa = Institution(code: 'mpesa', name: 'M-Pesa', logoKey: 'mpesa', isMobileMoney: true);

/// Banks that know the number answer with the name; the rest answer [miss].
class _Accounts implements PayoutAccountsRepository {
  _Accounts({this.knows = const {}, this.miss = const ServerFailure('Not found', status: 404)});

  final Set<String> knows;
  final Failure miss;
  final asked = <String>[];

  @override
  Future<Result<List<Institution>>> institutions(PayoutCountry country) async =>
      const Ok([_opay, _moniepoint, _palmpay, _gtbank, _mpesa]);

  @override
  Future<Result<VerifiedAccount>> verify(
    PayoutCountry country, {
    required String bankCode,
    required String number,
  }) async {
    asked.add(bankCode);
    if (!knows.contains(bankCode)) return Err(miss);
    return Ok(VerifiedAccount(bankCode: bankCode, number: number, accountName: 'TUNDE BELLO', bankName: 'OPay'));
  }

  @override
  Future<Result<SavedBank>> save(PayoutCountry country, VerifiedAccount account) async => Ok(
    SavedBank(
      recipientId: 'rcp_1',
      accountName: account.accountName,
      bankCode: account.bankCode,
      bankName: account.bankName,
      last4: account.number.substring(account.number.length - 4),
    ),
  );
}

AccountEntryCubit _cubit(_Accounts accounts) =>
    AccountEntryCubit(accounts, pause: Duration.zero, grace: Duration.zero, patience: const Duration(seconds: 2));

void main() {
  test('a phone-shaped number guesses the phone banks first', () {
    final ranked = AccountGuess.rank(
      '8031234567',
      const [_gtbank, _palmpay, _moniepoint, _opay, _mpesa],
      country: PayoutCountry.ng,
      method: SendMethod.bank,
    );
    expect(ranked.take(3), [_opay, _palmpay, _moniepoint]);
    expect(ranked, isNot(contains(_mpesa)));
  });

  test('the bank finds itself and the name shows', () async {
    final accounts = _Accounts(knows: {'999992'});
    final cubit = _cubit(accounts);
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.numberChanged('803 123 4567');

    expect(cubit.state.number, '8031234567');
    expect(cubit.state.verified?.accountName, 'TUNDE BELLO');
    expect(cubit.state.institution, _opay);
    expect(cubit.state.isVerifying, isFalse);
    expect(accounts.asked.length, lessThanOrEqualTo(AccountGuess.tries));
  });

  test('when no bank knows it, the guesses are ruled out and the person picks', () async {
    final cubit = _cubit(_Accounts());
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.numberChanged('8031234567');

    expect(cubit.state.verified, isNull);
    expect(cubit.state.ruledOut, isNotEmpty);
    expect(cubit.state.error, isNull);
  });

  test('when the banks do not answer, it says to tap the bank', () async {
    final cubit = _cubit(_Accounts(miss: const ServerFailure('Down', status: 503)));
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.numberChanged('8031234567');

    expect(cubit.state.error, "We couldn't find it on our own. Tap the bank.");
    expect(cubit.state.ruledOut, isEmpty);
  });

  test('a picked bank is checked and the account saves', () async {
    final cubit = _cubit(_Accounts(knows: {'058'}));
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.numberChanged('0123456789');

    await cubit.pickInstitution(_gtbank);
    final saved = await cubit.save();

    expect(cubit.state.verified?.bankCode, '058');
    expect(saved?.recipientId, 'rcp_1');
    expect(saved?.last4, '6789');
  });

  test('Kenya offers mobile money, and typing starts over when the kind changes', () async {
    final cubit = _cubit(_Accounts());
    addTearDown(cubit.close);
    await cubit.chooseCountry(PayoutCountry.ke);
    expect(SendMethod.methodsFor(PayoutCountry.ke), contains(SendMethod.mobileMoney));

    cubit.chooseMethod(SendMethod.mobileMoney);
    expect(cubit.state.providers, [_mpesa]);
    expect(cubit.state.number, isEmpty);
  });
}
