import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:fliq/features/cash_out/domain/repositories/payout_accounts_repository.dart';
import 'package:fliq/features/cash_out/presentation/cubit/account_entry_cubit.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/settings/presentation/screens/add_account_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Accounts implements PayoutAccountsRepository {
  @override
  Future<Result<List<Institution>>> institutions(PayoutCountry country) async => const Ok([
    Institution(code: '999992', name: 'OPay', logoKey: 'opay'),
    Institution(code: '058', name: 'GTBank', logoKey: 'gtbank'),
  ]);

  @override
  Future<Result<VerifiedAccount>> verify(
    PayoutCountry country, {
    required String bankCode,
    required String number,
  }) async => bankCode == '999992'
      ? Ok(VerifiedAccount(bankCode: bankCode, number: number, accountName: 'TUNDE BELLO', bankName: 'OPay'))
      : const Err(ServerFailure('Not found', status: 404));

  @override
  Future<Result<SavedBank>> save(PayoutCountry country, VerifiedAccount account) async => throw UnimplementedError();
}

void main() {
  testWidgets('type the number, the bank finds itself and the name is confirmed', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cubit = AccountEntryCubit(_Accounts(), pause: Duration.zero, grace: Duration.zero);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark, home: const AddAccountScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Add account'), findsOneWidget);
    expect(find.text('Account number'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '8031234567');
    await tester.pumpAndSettle();

    expect(find.text('TUNDE BELLO'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Save account'), findsOneWidget);
    expect(find.textContaining("can't be pulled back"), findsOneWidget);
  });
}
