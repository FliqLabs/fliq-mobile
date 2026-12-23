import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/home/domain/entities/month_summary.dart';
import 'package:fliq/features/home/presentation/widgets/home_cards.dart';
import 'package:fliq/features/invite/domain/entities/referral.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../earn/earn_fakes.dart';
import '../plan/plan_fixtures.dart';

ActivityItem _item(ActivityKind kind, String usd, int day, {String status = 'sent', int? naira}) => ActivityItem(
  id: '$kind$day$usd',
  kind: kind,
  status: status,
  at: DateTime(2026, 12, day, 12),
  partyName: 'Tunde Bello',
  usd: usd,
  nairaAmount: naira,
);

void main() {
  final now = DateTime(2026, 12, 12, 18);
  final history = [
    _item(ActivityKind.deposit, '125.00', 2, status: 'received'),
    _item(ActivityKind.payout, '50.00', 5, status: 'paid', naira: 76000),
    _item(ActivityKind.transferOut, '2.50', 6),
  ];

  group('which cards', () {
    test('paying a bank always shows, first', () {
      expect(HomeCards.cardsFor(history: const []), [HomeCard.cashOut]);
    });

    test('Verify to add naira leads while the identity is still needed, as on the iPhone', () {
      expect(HomeCards.cardsFor(history: const [], needsVerify: true), [HomeCard.verify, HomeCard.cashOut]);
      expect(HomeCards.verifyWords, ('Verify to add naira', 'Level 1 of 2, about a minute'));
    });

    test('all four, in the iPhone order', () {
      expect(HomeCards.cardsFor(history: history, fliqName: 'ada.fliq.near', earn: sampleOverview()), [
        HomeCard.cashOut,
        HomeCard.getPaid,
        HomeCard.earn,
        HomeCard.month,
      ]);
    });

    test('Plus only while there is one to buy, between Earn and the month', () {
      expect(HomeCards.cardsFor(history: history, earn: sampleOverview(), plan: freePlan()), [
        HomeCard.cashOut,
        HomeCard.earn,
        HomeCard.plus,
        HomeCard.month,
      ]);
      expect(HomeCards.cardsFor(history: const [], plan: plusPlan()), [HomeCard.cashOut]);
      expect(HomeCards.cardsFor(history: const [], plan: pendingPlan()), [HomeCard.cashOut]);
    });

    test('the Plus card names the price and what it buys', () {
      expect(HomeCards.plusWords(freePlan()), ('Get fliq Plus', r'50 covered sends and 2× points for $9.99'));
    });

    test('Invite while referrals are on with a link, between Earn and Plus', () {
      final on = ReferralOverview.fromJson(const {
        'enabled': true,
        'link': 'https://fliq.cash/i/ada',
        'inviter_points': 100,
      });
      expect(HomeCards.cardsFor(history: history, earn: sampleOverview(), plan: freePlan(), referrals: on), [
        HomeCard.cashOut,
        HomeCard.earn,
        HomeCard.invite,
        HomeCard.plus,
        HomeCard.month,
      ]);
      final off = ReferralOverview.fromJson(const {'enabled': false, 'link': 'https://fliq.cash/i/ada'});
      expect(HomeCards.cardsFor(history: const [], referrals: off), [HomeCard.cashOut]);
      final noLink = ReferralOverview.fromJson(const {'enabled': true});
      expect(HomeCards.cardsFor(history: const [], referrals: noLink), [HomeCard.cashOut]);
      expect(HomeCards.inviteWords(on), ('Earn 100 points per friend', 'Share your link, you both get points'));
    });

    test('Earn only once it is open to the account', () {
      expect(HomeCards.cardsFor(history: const [], earn: sampleOverview(enabled: false)), [HomeCard.cashOut]);
    });

    test('moves on every six seconds', () {
      expect(HomeCards.dwell, const Duration(seconds: 6));
    });
  });

  group('words', () {
    test('names show as @name', () {
      expect(HomeCards.display('ada.fliq.near'), '@ada');
      expect(HomeCards.display('kemi.near'), '@kemi');
      expect(HomeCards.display('tunde'), '@tunde');
    });

    test('pay any Nigerian bank, with the rate when known', () {
      expect(HomeCards.cashOutWords(1520), ('Pay any Nigerian bank', r'$1 = ₦1,520.00 right now'));
      expect(HomeCards.cashOutWords(null), ('Pay any Nigerian bank', 'Just paste the account number'));
    });

    test('get paid by name', () {
      expect(HomeCards.getPaidWords('ada.fliq.near'), ('Get paid by name', 'Just share @ada'));
    });

    test('Earn before and after money is in', () {
      expect(HomeCards.earnWords(sampleOverview(empty: true), hidden: false).$1, 'Earn on your dollars');
      final (title, detail) = HomeCards.earnWords(sampleOverview(), hidden: false);
      expect(title, contains('earning'));
      expect(detail, startsWith(r'+$'));
      expect(HomeCards.earnWords(sampleOverview(), hidden: true).$1, 'Earning');
    });

    test('the month sums in and out, and hides with the balance', () {
      final summary = MonthSummary.of(history, now: now);
      final (title, detail) = HomeCards.monthWords(summary, now, hidden: false);
      expect(title, r'+$125.00 in December');
      expect(detail, startsWith(r'$52.50 out, ₦'));
      expect(detail, endsWith('of it to banks'));
      expect(HomeCards.monthWords(summary, now, hidden: true), ('Your December', 'In and out, day by day'));
    });

    test('never names a provider or crypto', () {
      final words = [
        HomeCards.cashOutWords(1520),
        HomeCards.getPaidWords('ada.fliq.near'),
        HomeCards.earnWords(sampleOverview(), hidden: false),
      ].expand((pair) => [pair.$1, pair.$2]).join(' ').toLowerCase();
      for (final banned in ['paycrest', 'usdc', 'solana', 'crypto', 'fliq pay']) {
        expect(words, isNot(contains(banned)));
      }
    });
  });

  group('on screen', () {
    Widget host({required VoidCallback onSend, List<ActivityItem> items = const [], String? name}) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: HomeCards(
          history: items,
          hidesBalance: false,
          onSend: onSend,
          onGetPaid: () {},
          fliqName: name,
          nairaPerDollar: 1520,
          now: now,
        ),
      ),
    );

    testWidgets('one card shows no dots and opens Send', (tester) async {
      var sent = 0;
      await tester.pumpWidget(host(onSend: () => sent++));
      await tester.pump();
      expect(find.text('Pay any Nigerian bank'), findsOneWidget);
      expect(find.byType(AnimatedContainer), findsNothing);
      await tester.tap(find.text('Pay any Nigerian bank'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(sent, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('moves to the next card by itself', (tester) async {
      await tester.pumpWidget(host(onSend: () {}, items: history, name: 'ada.fliq.near'));
      await tester.pump();
      expect(find.byType(AnimatedContainer), findsNWidgets(3));
      await tester.pump(HomeCards.dwell);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Get paid by name'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
