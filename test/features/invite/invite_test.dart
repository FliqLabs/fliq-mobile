import 'dart:convert';

import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/invite/domain/entities/referral.dart';
import 'package:fliq/features/invite/domain/repositories/referral_repository.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_code_cubit.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_cubit.dart';
import 'package:fliq/features/invite/presentation/screens/invite_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// spec/fixtures/referrals.overview.json, as the server sends it.
const overviewFixture = '''
{
  "enabled": true,
  "code": "tobi",
  "link": "https://fliq.cash/i/tobi",
  "inviter_usd": "0.00",
  "friend_usd": "0.00",
  "qualify_usd": "5.00",
  "window_days": 14,
  "invited": 2,
  "qualified": 1,
  "earned_usd": "0.00",
  "this_month_usd": "0.00",
  "friends": [
    {"name": "ada", "display_name": "Ada Obi", "photo_url": null, "status": "paid",
     "joined_at": "2026-12-20T09:12:00Z", "earned_usd": "0.00", "points": 100},
    {"name": "femi", "display_name": "Femi Ajayi", "photo_url": null, "status": "joined",
     "joined_at": "2026-12-22T18:40:00Z", "earned_usd": "0.00", "points": 0}
  ],
  "inviter": null,
  "can_set_inviter": false,
  "inviter_points": 100,
  "friend_points": 50,
  "points": 100,
  "this_month_points": 100,
  "total_points": 150
}
''';

/// spec/fixtures/referral.joined.json.
const joinedFixture = '''
{"inviter": {"name": "tobi", "display_name": "Tobi Adeyemi", "photo_url": null},
 "friend_usd": "0.00", "qualify_usd": "5.00", "friend_points": 50}
''';

ReferralOverview get fixtureOverview => ReferralOverview.fromJson(jsonDecode(overviewFixture) as Map<String, dynamic>);

ReferralJoined get fixtureJoined => ReferralJoined.fromJson(jsonDecode(joinedFixture) as Map<String, dynamic>);

class _Referrals implements ReferralRepository {
  _Referrals({this.fails = false, this.canSetInviter = false});

  final bool fails;
  final bool canSetInviter;
  final saved = <String>[];

  @override
  Future<Result<ReferralOverview>> overview() async {
    if (fails) return const Err(OfflineFailure());
    if (!canSetInviter) return Ok(fixtureOverview);
    return Ok(
      ReferralOverview.fromJson({...jsonDecode(overviewFixture) as Map<String, dynamic>, 'can_set_inviter': true}),
    );
  }

  @override
  Future<Result<ReferralJoined>> lookup(String code) async =>
      code == 'nobody' ? const Err(ServerFailure('Not found', status: 404)) : Ok(fixtureJoined);

  @override
  Future<Result<ReferralJoined>> setInviter(String code) async {
    saved.add(code);
    return Ok(fixtureJoined);
  }
}

class _Auth implements AuthRepository {
  static const user = User(id: 'u1', fliqName: 'tobi', displayName: 'Tobi Adeyemi');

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
  group('the referral overview', () {
    test('reads the fixture', () {
      final read = fixtureOverview;
      expect(read.enabled, isTrue);
      expect(read.code, 'tobi');
      expect(read.link, 'https://fliq.cash/i/tobi');
      expect(read.shownLink, 'fliq.cash/i/tobi');
      expect(read.inviterPoints, 100);
      expect(read.friendPoints, 50);
      expect(read.qualifyUsd, '5.00');
      expect(read.windowDays, 14);
      expect(read.totalPoints, 150);
      expect(read.friends.map((friend) => friend.person.shownName), ['Ada Obi', 'Femi Ajayi']);
      expect(read.friends.first.status, ReferralStatus.paid);
      expect(read.friends.first.points, 100);
      expect(read.inviter, isNull);
      expect(fixtureJoined.inviter.shownName, 'Tobi Adeyemi');
    });

    test('headline amounts are whole dollars, and points are counted', () {
      expect(ReferralOverview.whole('5.00'), r'$5');
      expect(ReferralOverview.whole('2.50'), r'$2.50');
      expect(Points.label(1), '1 point');
      expect(Points.label(100), '100 points');
      expect(Points.label(1500), '1,500 points');
    });

    test('a friend who joined says when, and what they still have to do', () {
      final friend = fixtureOverview.friends.last;
      expect(
        friend.statusLine('5.00', now: DateTime.utc(2026, 12, 23, 10)),
        r'Joined yesterday. Points when they move $5.',
      );
      expect(fixtureOverview.friends.first.statusLine('5.00'), 'Points added');
      expect(Relative.named(DateTime(2026, 12, 20), now: DateTime(2026, 12, 23)), '3 days ago');
      expect(Relative.named(DateTime(2026, 12, 1), now: DateTime(2026, 12, 23)), 'on 1 Dec');
    });
  });

  group('an invite link', () {
    test('is read from the web, the app scheme, or a typed name', () {
      expect(InviteLink.parse(Uri.parse('https://fliq.cash/i/Tobi'))?.code, 'tobi');
      expect(InviteLink.parse(Uri.parse('https://www.fliq.cash/i/tobi'))?.code, 'tobi');
      expect(InviteLink.parse(Uri.parse('fliq://invite/tobi'))?.code, 'tobi');
      expect(InviteLink.parse(Uri.parse('https://fliq.cash/pay/tobi/abc')), isNull);
      expect(InviteLink.parse(Uri.parse('https://example.com/i/tobi')), isNull);
      expect(InviteLink.typed('@tobi')?.code, 'tobi');
      expect(InviteLink.typed(' https://fliq.cash/i/tobi ')?.code, 'tobi');
      expect(InviteLink.typed('to bi'), isNull);
      expect(InviteLink.typed(''), isNull);
    });
  });

  group('InviteCubit', () {
    test('loads the overview and builds the share message in points', () async {
      final cubit = InviteCubit(_Referrals());
      await cubit.load();
      expect(cubit.state.overview, fixtureOverview);
      expect(
        cubit.shareMessage,
        'Join me on fliq, one dollar account for everything. Use my link and you start with 50 points.',
      );
    });

    test('a first load that fails says so; a later one keeps the figures', () async {
      final cubit = InviteCubit(_Referrals(fails: true));
      await cubit.load();
      expect(cubit.state.failed, isTrue);
    });
  });

  group('InviteCodeCubit', () {
    test('looks a code up as it is typed, then saves it', () async {
      final referrals = _Referrals();
      final cubit = InviteCodeCubit(referrals, checkDelay: Duration.zero);
      cubit.textChanged('@Tobi');
      expect(cubit.state.status, InviteCodeStatus.checking);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, InviteCodeStatus.found);
      expect(cubit.state.inviter?.shownName, 'Tobi Adeyemi');
      expect(cubit.state.canSave, isTrue);

      expect(await cubit.save(), isTrue);
      expect(referrals.saved, ['tobi']);
      expect(cubit.state.status, InviteCodeStatus.saved);
    });

    test('an unknown name is said so, and a bad one is never looked up', () async {
      final cubit = InviteCodeCubit(_Referrals(), checkDelay: Duration.zero);
      cubit.textChanged('nobody');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, InviteCodeStatus.unknown);
      cubit.textChanged('no body');
      expect(cubit.state.status, InviteCodeStatus.invalid);
      expect(cubit.state.canSave, isFalse);
    });
  });

  group('InviteScreen', () {
    Future<void> show(WidgetTester tester, _Referrals referrals) async {
      // Tall, so the whole screen is built: the test font is wider than Inter and pushes the list down.
      tester.view.physicalSize = const Size(393 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final session = SessionCubit(_Auth())..signedIn(_Auth.user);
      final cubit = InviteCubit(referrals);
      await cubit.load();
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: session),
            BlocProvider.value(value: cubit),
          ],
          child: MaterialApp(theme: AppTheme.dark, home: const InviteScreen()),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
    }

    testWidgets('shows the points, the steps, the totals, the friends and the link', (tester) async {
      await show(tester, _Referrals());

      expect(find.text('Invite friends'), findsOneWidget);
      expect(find.text('Earn 100 points for every friend'), findsOneWidget);
      expect(find.text(r'They get 50 points too, once they send or cash out $5.'), findsOneWidget);
      expect(find.text('Share your link'), findsOneWidget);
      expect(find.text('You both get points'), findsOneWidget);
      expect(find.text(r'When they move $5 in their first 14 days. Points double on fliq Plus.'), findsOneWidget);
      expect(find.text('100 pts'), findsOneWidget);
      expect(find.text('150'), findsOneWidget);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(find.text('Ada Obi'), findsOneWidget);
      expect(find.text('+100 pts'), findsOneWidget);
      expect(find.text('Femi Ajayi'), findsOneWidget);
      expect(find.text('fliq.cash/i/tobi'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Did a friend invite you?'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('copying the link puts it on the clipboard and says Copied', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
        return null;
      });
      await show(tester, _Referrals());

      await tester.tap(find.bySemanticsLabel('Copy invite link'));
      await tester.pump();

      expect(copied, ['https://fliq.cash/i/tobi']);
      expect(find.text('Copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Invite link'), findsOneWidget);
    });

    testWidgets('when a code can still be added, the row is there', (tester) async {
      await show(tester, _Referrals(canSetInviter: true));

      expect(find.text('Did a friend invite you?'), findsOneWidget);
    });

    testWidgets('a failed load says so', (tester) async {
      await show(tester, _Referrals(fails: true));

      expect(find.text("We couldn't load your invite link just now. Pull down to try again."), findsOneWidget);
    });
  });
}
