import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_line.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:flutter_test/flutter_test.dart';

final _at = DateTime(2026, 12, 12, 10, 30);

ActivityItem _item(
  ActivityKind kind, {
  String status = 'pending',
  String party = 'Kemi Ade',
  String? near,
  String? institution,
  String? last4,
  String? usd = '5.00',
  String? local,
  String? currency,
  String? token,
  int? seconds,
  String? reason,
  String? provider,
  String? agent,
  String? txHash,
}) => ActivityItem(
  id: 'act_1',
  refId: 'ref_1',
  kind: kind,
  status: status,
  at: _at,
  partyName: party,
  nearAccount: near,
  institution: institution,
  last4: last4,
  usd: usd,
  localAmount: local,
  localCurrency: currency,
  token: token,
  seconds: seconds,
  reason: reason,
  provider: provider,
  agentName: agent,
  txHash: txHash,
);

const _gtbank = {'058': Institution(code: '058', name: 'GTBank', logoKey: 'gtbank')};

void main() {
  group('person transfers', () {
    test('money in from a person', () {
      final line = ActivityLine.of(
        _item(ActivityKind.transferIn, status: 'received', near: 'kemi.fliqaccount.near', txHash: 'H1'),
      );

      expect(line.title, 'Kemi Ade');
      expect(line.subtitle, '10:30 · kemi.fliqaccount.near');
      expect(line.amount, '+\$5.00');
      expect(line.statusText, 'Received');
      expect(line.tone, StatusTone.good);
      expect(line.category, 'Received');
      expect(line.badge, const PersonBadge(name: 'Kemi Ade', incoming: true));
      expect(line.steps.single.title, 'Received from Kemi Ade');
      expect(line.facts, [
        ('Status', 'Received'),
        ('Amount', '\$5.00'),
        ('From', 'kemi.fliqaccount.near'),
        ('Reference', 'ref_1'),
      ]);
      expect(line.txHash, 'H1');
    });

    test('money out to a person, still sending', () {
      final line = ActivityLine.of(_item(ActivityKind.transferOut, usd: '1234.5'));

      expect(line.amount, '−\$1,234.50');
      expect(line.statusText, 'Sending');
      expect(line.outcome, ActivityOutcome.moving);
      expect(line.category, 'Sent');
      expect(line.fact('To'), 'Kemi Ade');
    });

    test('a send to an outside wallet shows the wallet and its network', () {
      final line = ActivityLine.of(_item(ActivityKind.transferOut, status: 'sent', party: 'Base wallet 0x12ab...9f3c'));

      expect(line.title, 'Base wallet 0x12ab...9f3c');
      expect(line.badge, isA<SourceBadge>().having((badge) => badge.source.chainId, 'chain', 'base'));
      expect((line.badge as SourceBadge).source.tokenId, 'usdc');
      expect(line.statusText, 'Sent');
    });

    test('Tron and BNB wallets take USDT', () {
      final line = ActivityLine.of(_item(ActivityKind.transferOut, party: 'Tron wallet TXy12...abcd'));

      expect((line.badge as SourceBadge).source.tokenId, 'usdt');
    });

    test('a NEAR implicit account is shortened', () {
      final hex = 'c1df22${'0' * 54}f924';
      final line = ActivityLine.of(_item(ActivityKind.transferIn, party: hex));

      expect(line.title, 'c1df22…f924');
    });
  });

  group('deposits from any chain', () {
    test('landed', () {
      final line = ActivityLine.of(
        _item(
          ActivityKind.deposit,
          status: 'received',
          party: 'Received from Solana',
          token: '200 USDC',
          usd: '199.80',
          seconds: 31,
        ),
      );

      expect(line.title, 'Received from Solana');
      expect(line.subtitle, '10:30 · 31s');
      expect(line.amount, '+\$199.80');
      expect(line.dollars, '200 USDC');
      expect(line.statusText, 'Received');
      expect(line.badge, isA<SourceBadge>().having((badge) => badge.source.chainId, 'chain', 'solana'));
      expect(line.steps.map((step) => step.title), ['Sent on Solana', 'Delivered to your balance']);
      expect(line.steps.last.detail, '12 Dec, 10:30');
      expect(line.facts, [
        ('Status', 'Received'),
        ('You sent', '200 USDC'),
        ('Delivered', '\$199.80'),
        ('Network', 'Solana'),
        ('Reference', 'ref_1'),
      ]);
    });

    test('arriving', () {
      final line = ActivityLine.of(
        _item(ActivityKind.deposit, party: 'Received from BNB Chain', token: '50 USDT', usd: '49.90'),
      );

      expect(line.statusText, 'Arriving');
      expect(line.outcome, ActivityOutcome.moving);
      expect((line.badge as SourceBadge).source.chainId, 'bnb');
      expect(line.steps.last.done, isFalse);
      expect(line.fact('Network'), 'BNB Chain');
    });

    test('not received', () {
      final line = ActivityLine.of(
        _item(ActivityKind.deposit, status: 'failed', party: 'Received from Base', token: '20 USDC'),
      );

      expect(line.amount, '20 USDC');
      expect(line.dollars, isNull);
      expect(line.statusText, 'Not received');
      expect(line.tone, StatusTone.warning);
      expect(line.steps.last.title, 'Not received');
      expect(line.steps.last.detail, "Contact us and we'll sort it out.");
    });

    test('sent back', () {
      final line = ActivityLine.of(
        _item(ActivityKind.deposit, status: 'refunded', party: 'Received from Base', token: '20 USDC'),
      );

      expect(line.outcome, ActivityOutcome.failed);
      expect(line.fact('Status'), 'Refunded to you');
      expect(line.steps.last.title, 'Sent back to you');
    });

    test('the address closed with nothing in it', () {
      final line = ActivityLine.of(
        _item(ActivityKind.deposit, status: 'expired', party: 'Received from Base', token: '20 USDC'),
      );

      expect(line.steps.single.title, 'Not received');
      expect(line.facts.map((fact) => fact.$1), ['Status', 'Network', 'Reference']);
    });
  });

  group('bank top-ups', () {
    test('on its way, with the flag and the naira paid in', () {
      final line = ActivityLine.of(
        _item(ActivityKind.deposit, party: 'From your bank', local: '50000.00', currency: 'NGN', usd: '33.00'),
      );

      expect(line.badge, const NigerianBankBadge());
      expect(line.amount, '+\$33.00');
      expect(line.dollars, '₦50,000');
      expect(line.statusText, 'Arriving');
      expect(line.steps.first.title, 'Paid from your bank');
      expect(line.fact('Network'), 'your bank');
    });

    test('stopped by the bank', () {
      final line = ActivityLine.of(
        _item(ActivityKind.deposit, status: 'failed', party: 'From your bank', reason: 'bank_stopped'),
      );

      expect(line.facts, [('Status', 'Stopped'), ('Reference', 'ref_1')]);
      expect(line.steps.last.title, 'Stopped before your balance');
    });
  });

  group('cash-outs', () {
    ActivityItem payout({String status = 'paid', String? reason}) => _item(
      ActivityKind.payout,
      status: status,
      party: 'TUNDE BELLO',
      institution: '058',
      last4: '1234',
      usd: '45.00',
      local: '68816.00',
      currency: 'NGN',
      provider: 'paycrest',
      seconds: 12,
      reason: reason,
    );

    test('paid', () {
      final line = ActivityLine.of(payout(), institutions: _gtbank, bankReference: '000013261219');

      expect(line.title, 'TUNDE BELLO');
      expect(line.subtitle, '10:30 · Paycrest · GTBank · 12s');
      expect(line.amount, '₦68,816');
      expect(line.dollars, '\$45.00');
      expect(line.statusText, 'Paid');
      expect(line.badge, const BankBadge(name: 'TUNDE BELLO', logoKey: 'gtbank'));
      expect(line.steps.last.title, 'Paid into GTBank by Paycrest');
      expect(line.facts, [
        ('Status', 'Paid'),
        ('They receive', '₦68,816'),
        ('From your balance', '\$45.00'),
        ('Paid out by', 'Paycrest'),
        ('Bank', 'GTBank'),
        ('Account', '•••• 1234'),
        ('NIP session ID', '000013261219'),
        ('Reference', 'ref_1'),
      ]);
      expect(line.cashOutId, 'ref_1');
    });

    test('sending', () {
      final line = ActivityLine.of(payout(status: 'pending'));

      expect(line.statusText, 'Sending');
      expect(line.steps.last.title, 'Paying out with Paycrest');
      expect(line.fact('Bank'), '058');
    });

    test('refunded', () {
      final line = ActivityLine.of(payout(status: 'refunded'));

      expect(line.amount, '\$45.00');
      expect(line.dollars, isNull);
      expect(line.subtitle, '10:30 · Not paid, refunded to you');
      expect(line.steps.last.title, 'Back in your balance');
    });

    test('failed', () {
      final line = ActivityLine.of(payout(status: 'failed'));

      expect(line.statusText, 'Failed');
      expect(line.tone, StatusTone.danger);
      expect(line.steps.last.title, "Paycrest couldn't pay");
    });

    test('never started', () {
      final line = ActivityLine.of(payout(status: 'failed', reason: 'not_started'));

      expect(line.subtitle, "10:30 · Didn't start, nothing moved");
      expect(line.fact('From your balance'), 'Nothing moved');
      expect(line.steps.single.title, "Didn't start");
    });

    test('Kenyan shillings', () {
      final line = ActivityLine.of(_item(ActivityKind.payout, local: '6450.00', currency: 'KES'));

      expect(line.amount, 'KSh 6,450');
    });

    test('a kind fliq does not know yet reads as a cash-out', () {
      final line = ActivityLine.of(_item(ActivityKind.unknown, status: 'paid'));

      expect(line.category, 'Cash out');
      expect(line.amount, '\$5.00');
    });
  });

  test('an agent payment the vault refused', () {
    final line = ActivityLine.of(
      _item(
        ActivityKind.refused,
        status: 'refused',
        party: 'ADA OBI',
        agent: 'Claude',
        reason: 'over_daily_cap',
        local: '15000',
        currency: 'NGN',
      ),
    );

    expect(line.title, 'Claude · ADA OBI');
    expect(line.amount, '₦15,000');
    expect(line.statusText, 'Refused');
    expect(line.subtitle, '10:30 · over daily cap');
    expect(line.steps.first.title, 'Claude asked to pay ADA OBI');
    expect(line.fact('Why'), 'over daily cap');
  });
}
