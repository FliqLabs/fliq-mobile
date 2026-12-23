import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/plan/domain/entities/plan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'plan_fixtures.dart';

DollarSendDraft _draft({String fee = '0.00', String currency = 'USD'}) => DollarSendDraft(
  sendId: 'sos_1',
  toName: 'Tobi A.',
  usd: '5.00',
  feeUsd: fee,
  receiveAmount: '5.00',
  receiveCurrency: currency,
  approval: const Approval(body: '{}', rpId: 'fliq.cash', credentialIds: []),
);

void main() {
  group('the free and Plus fixtures read as the screens show them', () {
    test('free', () {
      final free = freePlan();
      expect(free.kind, PlanKind.free);
      expect(free.isPlus, isFalse);
      expect(free.isOn, isFalse);
      expect(free.price, r'$9.99');
      expect(free.sendsLine, '3 of 5 free sends left');
      expect(free.settingsLabel, '3 free sends left');
      expect(free.buyLabel, r'Get fliq Plus · $9.99');
      expect(free.covers, '50 sends for 30 days');
      expect(free.points.balance, 150);
      expect(free.history, hasLength(2));
      expect(free.resetsAt, DateTime.utc(2027, 1, 22, 10));
      expect(free.endsAt, isNull);
    });

    test('plus', () {
      final plus = plusPlan();
      expect(plus.isPlus, isTrue);
      expect(plus.isOn, isTrue);
      expect(plus.sendsLine, '47 of 50 covered sends left');
      expect(plus.settingsLabel, 'On until Jan 22');
      expect(plus.buyLabel, r'Add another 30 days · $9.99');
      expect(plus.points.multiplier, 2);
      expect(plus.history, hasLength(3));
    });

    test('a payment that has not landed yet already counts as on', () {
      final pending = pendingPlan();
      expect(pending.isPlus, isFalse);
      expect(pending.isOn, isTrue);
      expect(pending.settingsLabel, 'Starting');
      expect(pending.buyLabel, r'Add another 30 days · $9.99');
    });
  });

  test('a purchase is a draft with the plan attached', () {
    final purchase = plusPurchase();
    expect(purchase.planId, 'pln_01m9kd2x4c8t7q6n5r3w2y1z0c');
    expect(purchase.draft.toName, 'fliq Plus');
    expect(purchase.draft.usd, '9.99');
    expect(purchase.draft.feeUsd, '0.00');
    expect(purchase.draft.approval.credentialIds, ['AAAAAAAAAAAAAAAAAAAAAA']);
  });

  test('points read in words', () {
    expect(PlanOverview.pointsWords(1), '1 point');
    expect(PlanOverview.pointsWords(150), '150 points');
    expect(PlanOverview.pointsWords(1200), '1,200 points');
  });

  group('the fee note on a send', () {
    test('says why once the covered sends are used up', () {
      expect(
        freePlan().feeNote(_draft(fee: '0.20')),
        'Your 5 covered sends are used up for now. fliq Plus covers 50 a month.',
      );
    });

    test('stays quiet while the send is free, for a bank, or before the plan is on', () {
      expect(freePlan().feeNote(_draft()), isNull);
      expect(freePlan().feeNote(_draft(fee: '0.20', currency: 'NGN')), isNull);
      final off = PlanOverview(
        enabled: false,
        kind: PlanKind.free,
        coveredSends: 5,
        coveredSendsLeft: 0,
        resetsAt: null,
        endsAt: null,
        pending: false,
        feeUsd: '0.20',
        points: const PlanPoints(balance: 0, thisMonth: 0, multiplier: 1),
        plus: freePlan().plus,
        free: freePlan().free,
        history: const [],
      );
      expect(off.feeNote(_draft(fee: '0.20')), isNull);
    });
  });

  test('the price and the plan never change by themselves', () {
    final plus = freePlan().plus;
    expect(plus.priceUsd, '9.99');
    expect(plus.coveredSends, 50);
    expect(plus.days, 30);
    expect(plus.pointsMultiplier, 2);
    expect(freePlan().free.coveredSends, 5);
    expect(freePlan().feeUsd, '0.20');
  });
}
