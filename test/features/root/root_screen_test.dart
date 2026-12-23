import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/fliq_tab_bar.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_cubit.dart';
import 'package:fliq/features/home/presentation/cubit/home_cubit.dart';
import 'package:fliq/features/invite/domain/entities/referral.dart';
import 'package:fliq/features/invite/domain/repositories/referral_repository.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_cubit.dart';
import 'package:fliq/features/root/presentation/screens/root_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../earn/earn_fakes.dart';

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

class _Referrals implements ReferralRepository {
  _Referrals({required this.enabled});

  final bool enabled;

  @override
  Future<Result<ReferralOverview>> overview() async =>
      Ok(ReferralOverview.fromJson({'enabled': enabled, 'link': 'https://fliq.cash/i/ada', 'inviter_points': 100}));
  @override
  Future<Result<ReferralJoined>> setInviter(String code) async => const Err(OfflineFailure());
  @override
  Future<Result<ReferralJoined>> lookup(String code) async => const Err(OfflineFailure());
}

class _Auth implements AuthRepository {
  static const user = User(id: 'u1', fliqName: 'ada.fliqaccount.near', displayName: 'Ada');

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

void main() {
  test('the tabs are the iPhone tabItems: Home, Earn, Invite only while it is on, Activity', () {
    expect(RootScreen.tabsFor(invites: true), [RootTab.home, RootTab.earn, RootTab.invite, RootTab.activity]);
    expect(RootScreen.tabsFor(invites: false), [RootTab.home, RootTab.earn, RootTab.activity]);
    expect([for (final tab in RootTab.values) RootScreen.tab(tab).label], ['Home', 'Earn', 'Invite', 'Activity']);
  });

  Future<ValueNotifier<bool>> show(WidgetTester tester, {required bool invites}) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = SessionCubit(_Auth());
    final earn = EarnCubit(earn: FakeEarn(), balances: FakeBalances());
    final home = HomeCubit(FakeBalances());
    final invite = InviteCubit(_Referrals(enabled: invites));
    await tester.runAsync(() => Future.wait([session.start(), earn.load(), home.refresh(), invite.load()]));
    final recipients = ValueNotifier(false);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: session),
          BlocProvider.value(value: home),
          BlocProvider(create: (_) => ActivityCubit(_Activity())),
          BlocProvider.value(value: earn),
          BlocProvider.value(value: invite),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: RootScreen(recipientsOpen: recipients),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return recipients;
  }

  testWidgets('Invite is a tab while referrals are on, and opens the invite screen', (tester) async {
    await show(tester, invites: true);
    for (final label in ['Home', 'Earn', 'Invite', 'Activity']) {
      expect(find.bySemanticsLabel(label), findsWidgets);
    }
    await tester.tap(find.bySemanticsLabel('Invite').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Invite friends'), findsOneWidget);
  });

  testWidgets('no Invite tab while referrals are off', (tester) async {
    await show(tester, invites: false);
    expect(find.bySemanticsLabel('Invite'), findsNothing);
    expect(find.bySemanticsLabel('Activity'), findsWidgets);
  });

  testWidgets('Home has no People row, and the bar steps aside while Recipients is in', (tester) async {
    final recipients = await show(tester, invites: true);
    expect(find.text('People'), findsNothing);
    expect(find.text('Add money'), findsOneWidget);
    expect(find.byType(FliqTabBar), findsOneWidget);

    recipients.value = true;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FliqTabBar), findsNothing);

    recipients.value = false;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FliqTabBar), findsOneWidget);
  });
}
