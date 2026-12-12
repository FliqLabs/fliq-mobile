import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recipients extends Mock implements RecipientsRepository {}

void main() {
  late _Recipients recipients;
  final asked = <String>[];

  VerifiedAccount account(String code) =>
      VerifiedAccount(bankCode: code, number: '8012345678', accountName: 'ADA OBI', bankName: 'Bank $code');

  setUp(() {
    recipients = _Recipients();
    asked.clear();
  });

  void answer(String Function(String code) outcome, {Duration delay = Duration.zero}) {
    when(
      () => recipients.verify(
        bankCode: any(named: 'bankCode'),
        number: any(named: 'number'),
      ),
    ).thenAnswer((call) async {
      final code = call.namedArguments[#bankCode] as String;
      asked.add(code);
      await Future<void>.delayed(delay);
      return outcome(code) == 'yes'
          ? Ok(account(code))
          : const Err<VerifiedAccount>(ServerFailure('Not here', status: 404));
    });
  }

  test('shows the first bank that answers without waiting on slower groups', () async {
    answer((code) => code == '999992' ? 'yes' : 'no');
    final finder = BankFinder(recipients, stagger: const Duration(seconds: 5));

    final found = await finder.find('8012345678').timeout(const Duration(seconds: 1));

    expect(found, account('999992'));
    expect(asked, hasLength(BankFinder.wave));
  });

  test('asks saved banks first', () async {
    answer((code) => code == '058' ? 'yes' : 'no');
    final finder = BankFinder(recipients, stagger: const Duration(seconds: 5));

    await finder.find('8012345678', savedCodes: ['058']);

    expect(asked.first, '058');
  });

  test('says nothing was found once every bank has answered', () async {
    answer((_) => 'no');
    final finder = BankFinder(recipients, stagger: Duration.zero);

    expect(await finder.find('8012345678'), isNull);
    expect(asked, hasLength(BankFinder.likely.length));
  });
}
