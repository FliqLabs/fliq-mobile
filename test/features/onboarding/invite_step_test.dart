import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/invite/domain/entities/referral.dart';
import 'package:fliq/features/invite/domain/repositories/referral_repository.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_code_cubit.dart';
import 'package:fliq/features/onboarding/domain/entities/fliq_name.dart';
import 'package:fliq/features/onboarding/domain/entities/name_claim.dart';
import 'package:fliq/features/onboarding/domain/repositories/names_repository.dart';
import 'package:fliq/features/onboarding/presentation/cubit/claim_name_cubit.dart';
import 'package:fliq/features/onboarding/presentation/screens/claim_name_screen.dart';
import 'package:fliq/features/onboarding/presentation/widgets/invite_step.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Names extends Mock implements NamesRepository {}

class _Referrals implements ReferralRepository {
  final saved = <String>[];

  static const tobi = ReferralJoined(
    inviter: ReferralPerson(name: 'tobi', displayName: 'Tobi Adeyemi'),
    friendUsd: '0.50',
    friendPoints: 50,
    qualifyUsd: '5.00',
  );

  @override
  Future<Result<ReferralOverview>> overview() async => const Err(OfflineFailure());

  @override
  Future<Result<ReferralJoined>> lookup(String code) async =>
      code == 'nobody' ? const Err(ServerFailure('Not found', status: 404)) : const Ok(tobi);

  @override
  Future<Result<ReferralJoined>> setInviter(String code) async {
    saved.add(code);
    return const Ok(tobi);
  }
}

void main() {
  final kemi = FliqName.parse('kemi')!;
  const claimed = User(id: 'usr_1', fliqName: 'kemi.fliqaccount.near');

  setUpAll(() => registerFallbackValue(kemi));

  late _Names names;
  late _Referrals referrals;
  late ClaimNameCubit claim;

  setUp(() {
    names = _Names();
    referrals = _Referrals();
    when(() => names.isAvailable(kemi)).thenAnswer((_) async => const Ok(true));
    when(() => names.claim(kemi, idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Ok(NameClaimed(claimed)));
    claim = ClaimNameCubit(names, checkDelay: Duration.zero, pendingDelay: Duration.zero);
  });

  Future<void> pumpClaimed(WidgetTester tester) async {
    await tester.pumpWidget(
      BlocProvider.value(
        value: claim,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: ClaimNameScreen(invite: () => InviteCodeCubit(referrals, checkDelay: Duration.zero)),
        ),
      ),
    );
    claim.textChanged('kemi');
    await tester.pump(const Duration(milliseconds: 20));
    await claim.claim();
    await tester.pump(ClaimNameScreen.push);
    await tester.pump(ClaimNameScreen.push);
  }

  testWidgets('after the name comes the invite step, and Skip goes to the profile', (tester) async {
    await pumpClaimed(tester);
    expect(claim.state.step, ClaimStep.invite);
    expect(find.text('Did a friend invite you?'), findsOneWidget);
    expect(find.text('Add their name and you both get points after your first \$5'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump(ClaimNameScreen.push);
    await tester.pump(ClaimNameScreen.push);
    expect(claim.state.step, ClaimStep.profile);
    expect(find.text('Add a face to it'), findsOneWidget);
    expect(find.text('@kemi is yours'), findsOneWidget);
    expect(referrals.saved, isEmpty);
  });

  testWidgets("a friend's name is looked up, saved on Continue, then the profile follows", (tester) async {
    await pumpClaimed(tester);
    await tester.enterText(find.descendant(of: find.byType(InviteStep), matching: find.byType(TextField)), 'tobi');
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('Tobi Adeyemi invited you'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(ClaimNameScreen.push);
    await tester.pump(ClaimNameScreen.push);
    expect(referrals.saved, ['tobi']);
    expect(claim.state.step, ClaimStep.profile);
  });

  testWidgets('the account under the hood never shows during onboarding', (tester) async {
    await pumpClaimed(tester);
    await tester.tap(find.text('Skip'));
    await tester.pump(ClaimNameScreen.push);
    await tester.pump(ClaimNameScreen.push);
    expect(find.textContaining('.near'), findsNothing);
    expect(find.textContaining('fliqaccount'), findsNothing);
    expect(find.text('Account'), findsNothing);
  });
}
