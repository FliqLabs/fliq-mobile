import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/swipe_to_send.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/earn/domain/entities/earn_overview.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_cubit.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_move_cubit.dart';
import 'package:fliq/features/earn/presentation/screens/earn_screen.dart';
import 'package:fliq/features/home/presentation/cubit/home_cubit.dart';
import 'package:fliq/features/root/presentation/screens/root_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'earn_fakes.dart';

class _Stamper implements PasskeyStamper {
  @override
  Future<String> stamp(Approval approval) async => 'stamp';
}

class _Activity implements ActivityRepository {
  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) async =>
      const Ok(ActivityPage(items: <ActivityItem>[]));
  @override
  ActivityPage? get last => null;
  @override
  Future<ActivityPage?> remembered() async => null;
  @override
  Future<void> forget() async {}
}

class _Auth implements AuthRepository {
  static const user = User(id: 'u1', fliqName: 'ada.fliq.near', displayName: 'Ada');

  @override
  Stream<void> get signedOut => const Stream.empty();
  @override
  Future<bool> hasSession() async => true;
  @override
  Future<Result<void>> sendLink(String email) async => const Ok(null);
  @override
  Future<Result<User>> verifyLink(String token) async => const Ok(user);
  @override
  Future<Result<User>> signInWithGoogle(String idToken, {required String publicKey}) async => const Ok(user);
  @override
  Future<Result<User>> currentUser() async => const Ok(user);
  @override
  Future<Result<PasskeyChallenge>> passkeyChallenge(PasskeyPurpose purpose) async =>
      const Ok(PasskeyChallenge(challengeId: 'c', options: {}));
  @override
  Future<Result<User>> finishPasskey(
    PasskeyPurpose purpose,
    String challengeId,
    Map<String, dynamic> credential,
  ) async => const Ok(user);
  @override
  Future<void> signOut() async {}
}

/// Earn has things that keep moving (the live balance, the rate bars), so it never settles: pump a while instead.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  EarnMoveCubit moveFor(FakeEarn earn, EarnMoveRequest request) => EarnMoveCubit(
    product: request.product,
    direction: request.direction,
    choices: request.choices,
    availableCents: request.availableCents,
    earn: earn,
    balances: FakeBalances(),
    signer: PasskeySendSigner(_Stamper()),
    pollInterval: Duration.zero,
  );

  Future<EarnCubit> showEarn(WidgetTester tester, FakeEarn earn, {String balance = '50.00'}) async {
    phone(tester);
    final cubit = EarnCubit(earn: earn, balances: FakeBalances(balance));
    await tester.runAsync(cubit.load);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light,
          home: EarnScreen(moves: (request) => moveFor(earn, request)),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    return cubit;
  }

  testWidgets('Earn shows the balance, the rate, the way in and out, and each lender', (tester) async {
    await showEarn(tester, FakeEarn());

    expect(find.text('Earn'), findsOneWidget);
    expect(find.text('8.38% a year'), findsOneWidget);
    expect(find.text(r'+$0.04 earned'), findsOneWidget);
    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Kamino'), findsOneWidget);
    expect(find.text('Jupiter Lend'), findsOneWidget);
    expect(find.text(r'$250.04'), findsOneWidget);
    expect(find.text(EarnScreen.disclaimer), findsOneWidget);
    expect(find.bySemanticsLabel('How Earn works'), findsOneWidget);
  });

  testWidgets('nothing in yet: start earning at the best rate', (tester) async {
    await showEarn(tester, FakeEarn(overview: sampleOverview(empty: true)));

    expect(find.text('Start earning'), findsOneWidget);
    expect(find.text('Withdraw'), findsNothing);
    expect(find.text('8.38% a year'), findsOneWidget);
  });

  testWidgets('nothing to put in: add money first', (tester) async {
    await showEarn(tester, FakeEarn(overview: sampleOverview(empty: true)), balance: '0.00');

    expect(find.text('Add money to start'), findsOneWidget);
  });

  testWidgets('closed to the account: says only that, with no rates', (tester) async {
    await showEarn(tester, FakeEarn(overview: sampleOverview(enabled: false, empty: true)));

    expect(find.text("Earn isn't open for your account yet"), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text(EarnScreen.disclaimer), findsNothing);
  });

  testWidgets('Add opens the amount with the best lender picked and both side by side', (tester) async {
    await showEarn(tester, FakeEarn());
    await tester.tap(find.text('Add'));
    await settle(tester);

    expect(find.text('Add to Earn'), findsOneWidget);
    expect(find.text('Enter an amount'), findsOneWidget);
    expect(find.text(r'Use all $50'), findsOneWidget);
    expect(find.text('8.38%'), findsWidgets);
    expect(find.text('3.03%'), findsWidgets);

    await tester.tap(find.text('5').last);
    await tester.pump();
    expect(find.text(r'$5'), findsOneWidget);
    expect(find.text(r'Earns about $0.41 a year'), findsOneWidget);
    expect(find.text(r'Slide to add $5'), findsOneWidget);
  });

  testWidgets('sliding the whole way moves the money and celebrates', (tester) async {
    final earn = FakeEarn();
    await showEarn(tester, earn);
    await tester.tap(find.text('Add'));
    await settle(tester);
    await tester.tap(find.text('5').last);
    await tester.pump();

    await tester.drag(find.byType(SwipeToSend), const Offset(400, 0));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(seconds: 2));

    expect(earn.drafts.single['cents'], 500);
    expect(find.text('Now earning 8.38% a year with Kamino'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a short slide springs back and moves nothing', (tester) async {
    final earn = FakeEarn();
    await showEarn(tester, earn);
    await tester.tap(find.text('Add'));
    await settle(tester);
    await tester.tap(find.text('5').last);
    await tester.pump();

    await tester.drag(find.byType(SwipeToSend), const Offset(80, 0));
    await settle(tester);
    expect(earn.drafts, isEmpty);
  });

  testWidgets('Withdraw opens the amount with what the lender holds', (tester) async {
    await showEarn(tester, FakeEarn());
    await tester.tap(find.text('Withdraw'));
    await settle(tester);

    expect(find.text('Withdraw'), findsWidgets);
    expect(find.text(r'Use all $250.04'), findsOneWidget);
    await tester.tap(find.text(r'Use all $250.04'));
    await tester.pump();
    expect(find.text(r'Slide to withdraw $250.04'), findsOneWidget);
  });

  testWidgets('more than there is says not enough', (tester) async {
    await showEarn(tester, FakeEarn());
    await tester.tap(find.text('Add'));
    await settle(tester);
    for (final key in ['9', '9']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(find.text('Not enough'), findsOneWidget);
    expect(find.text(r'You have $50'), findsOneWidget);
  });

  testWidgets('the tab bar shows Home, Earn and Activity and switches between them', (tester) async {
    phone(tester);
    final session = SessionCubit(_Auth());
    final earn = EarnCubit(earn: FakeEarn(), balances: FakeBalances());
    final home = HomeCubit(FakeBalances());
    await tester.runAsync(() => Future.wait([session.start(), earn.load(), home.refresh()]));
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: session),
          BlocProvider.value(value: home),
          BlocProvider(create: (_) => ActivityCubit(_Activity())),
          BlocProvider.value(value: earn),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: const RootScreen()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    for (final label in ['Home', 'Earn', 'Activity']) {
      expect(find.bySemanticsLabel(label), findsWidgets);
    }
    expect(find.text('Add money'), findsOneWidget);

    // The bar is icons only (23 Dec 2026), so a tab is found by the label it reads out.
    await tester.tap(find.bySemanticsLabel('Earn').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(EarnScreen.disclaimer), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Activity').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Activity'), findsWidgets);
  });

  test('the Home Earn card reads as on the iPhone', () {
    // The card's words come from the overview; covered through the Home screen shots too.
    expect(sampleOverview(empty: true).bestApy, '0.0838');
    expect(EarnRate.percent(sampleOverview().apy), '8.38%');
  });
}
