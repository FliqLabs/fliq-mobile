import 'package:fliq/features/plan/data/datasources/plan_remote_data_source.dart';
import 'package:fliq/features/plan/domain/entities/plan.dart';

/// spec/fixtures/plan.free.json, as the server sends it.
const planFreeJson = <String, dynamic>{
  'enabled': true,
  'plan': 'free',
  'covered_sends': 5,
  'covered_sends_left': 3,
  'resets_at': '2027-01-22T10:00:00Z',
  'ends_at': null,
  'pending': false,
  'fee_usd': '0.20',
  'points': {'balance': 150, 'this_month': 150, 'multiplier': 1},
  'plus': {'price_usd': '9.99', 'covered_sends': 50, 'days': 30, 'points_multiplier': 2},
  'free': {'covered_sends': 5, 'days': 30},
  'history': [
    {
      'points': 100,
      'kind': 'referral_inviter',
      'note': 'A friend you invited made their first move',
      'at': '2026-12-21T09:40:00Z',
    },
    {'points': 50, 'kind': 'referral_friend', 'note': 'Your first move on fliq', 'at': '2026-12-19T14:05:00Z'},
  ],
};

/// spec/fixtures/plan.plus.json.
const planPlusJson = <String, dynamic>{
  'enabled': true,
  'plan': 'plus',
  'covered_sends': 50,
  'covered_sends_left': 47,
  'resets_at': null,
  'ends_at': '2027-01-22T10:00:00Z',
  'pending': false,
  'fee_usd': '0.20',
  'points': {'balance': 350, 'this_month': 350, 'multiplier': 2},
  'plus': {'price_usd': '9.99', 'covered_sends': 50, 'days': 30, 'points_multiplier': 2},
  'free': {'covered_sends': 5, 'days': 30},
  'history': [
    {
      'points': 200,
      'kind': 'referral_inviter',
      'note': 'A friend you invited made their first move',
      'at': '2026-12-22T09:40:00Z',
    },
    {
      'points': 100,
      'kind': 'referral_inviter',
      'note': 'A friend you invited made their first move',
      'at': '2026-12-21T09:40:00Z',
    },
    {'points': 50, 'kind': 'referral_friend', 'note': 'Your first move on fliq', 'at': '2026-12-19T14:05:00Z'},
  ],
};

/// spec/fixtures/plus.purchase.json.
const plusPurchaseJson = <String, dynamic>{
  'send_id': 'sos_01m9kd2x4c8t7q6n5r3w2y1z0b',
  'to_name': 'fliq Plus',
  'usd': '9.99',
  'fee_usd': '0.00',
  'receive': {'amount': '9.99', 'currency': 'USD'},
  'cash_out_id': null,
  'approval': {
    'body': '{}',
    'rp_id': 'fliq.cash',
    'credential_ids': ['AAAAAAAAAAAAAAAAAAAAAA'],
  },
  'plan_id': 'pln_01m9kd2x4c8t7q6n5r3w2y1z0c',
};

PlanOverview freePlan() => PlanRemoteDataSource.planFrom(planFreeJson);
PlanOverview plusPlan() => PlanRemoteDataSource.planFrom(planPlusJson);
PlusPurchase plusPurchase() => PlanRemoteDataSource.purchaseFrom(plusPurchaseJson);

PlanOverview pendingPlan() => PlanRemoteDataSource.planFrom({...planFreeJson, 'pending': true});
