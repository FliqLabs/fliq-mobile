import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/features/earn/domain/entities/earn_overview.dart';
import 'package:fliq/features/earn/domain/repositories/earn_repository.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';

const kamino = EarnProduct(
  id: 'kamino',
  name: 'Kamino',
  description: "Lent on Kamino, Solana's largest lending market. Take it out anytime.",
  apy: '0.0838',
  supplyApy: '0.0838',
  rewardsApy: '0.0000',
  balanceUsd: '250.04',
  balanceKnown: true,
);

const jupiter = EarnProduct(
  id: 'jupiter',
  name: 'Jupiter Lend',
  description: 'Lent on Jupiter Lend. Take it out anytime.',
  apy: '0.0303',
  supplyApy: '0.0276',
  rewardsApy: '0.0027',
  balanceUsd: '0.00',
  balanceKnown: true,
);

EarnOverview sampleOverview({bool enabled = true, bool empty = false}) => EarnOverview(
  enabled: enabled,
  balanceUsd: empty ? '0.00' : '250.04',
  earnedUsd: empty ? '0.00' : '0.04',
  apy: empty ? '0.0000' : '0.0838',
  perDayUsd: empty ? '0.00' : '0.05',
  products: [jupiter, if (empty) kamino.copyEmpty() else kamino],
);

extension on EarnProduct {
  EarnProduct copyEmpty() => EarnProduct(
    id: id,
    name: name,
    description: description,
    apy: apy,
    supplyApy: supplyApy,
    rewardsApy: rewardsApy,
    balanceUsd: '0.00',
    balanceKnown: true,
  );
}

const approval = Approval(body: '{}', rpId: 'fliq.cash', credentialIds: ['cred']);

DollarSendDraft draftOf(String usd, String to) => DollarSendDraft(
  sendId: 'sos_earn',
  toName: to,
  usd: usd,
  feeUsd: '0.00',
  receiveAmount: usd,
  receiveCurrency: 'USD',
  approval: approval,
);

/// Earn that answers from memory. Nothing leaves the test.
class FakeEarn implements EarnRepository {
  FakeEarn({
    EarnOverview? overview,
    this.draftFailure,
    this.approveFailure,
    this.outcome = DollarSendState.sending,
    List<SendProgress>? progress,
    this.overviewFails = false,
  }) : current = overview ?? earnOverview,
       progressSteps = progress ?? [SendProgress.pending, SendProgress.confirmed];

  static final earnOverview = sampleOverview();

  EarnOverview current;
  final Failure? draftFailure;
  final Failure? approveFailure;
  final DollarSendState outcome;
  final List<SendProgress> progressSteps;
  bool overviewFails;
  final drafts = <Map<String, Object?>>[];
  final approvals = <String>[];
  final keys = <String>[];
  var renewed = 0;
  var looks = 0;

  @override
  Future<Result<EarnOverview>> overview() async => overviewFails ? const Err(OfflineFailure()) : Ok(current);

  @override
  Future<Result<DollarSendDraft>> draftMove({
    required String product,
    required EarnDirection direction,
    required int cents,
    required bool all,
    required String idempotencyKey,
  }) async {
    drafts.add({'product': product, 'direction': direction, 'cents': cents, 'all': all});
    keys.add(idempotencyKey);
    if (draftFailure case final failure?) return Err(failure);
    final usd = '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
    return Ok(draftOf(usd, product == 'kamino' ? 'Kamino' : 'Jupiter Lend'));
  }

  @override
  Future<Result<Approval>> renew(String sendId) async {
    renewed++;
    return const Ok(approval);
  }

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof, {required String idempotencyKey}) async {
    approvals.add(sendId);
    keys.add(idempotencyKey);
    if (approveFailure case final failure? when approvals.length == 1) return Err(failure);
    return Ok(outcome);
  }

  @override
  Future<Result<SendProgress>> progress(String sendId) async {
    final step = progressSteps[looks.clamp(0, progressSteps.length - 1)];
    looks++;
    return Ok(step);
  }
}

class FakeBalances implements BalanceRepository {
  FakeBalances([this.usd = '50.00']);

  final String usd;

  @override
  Future<Result<DollarBalance>> balance() async => Ok(DollarBalance(usd: usd, onTheWayUsd: '0'));
}
