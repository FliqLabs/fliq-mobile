import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/features/earn/data/datasources/earn_remote_data_source.dart';
import 'package:fliq/features/earn/domain/entities/earn_overview.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_cubit.dart';
import 'package:fliq/features/earn/presentation/cubit/earn_move_cubit.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:flutter_test/flutter_test.dart';

import 'earn_fakes.dart';

class _Stamper implements PasskeyStamper {
  _Stamper({this.cancels = false});

  final bool cancels;
  var stamps = 0;

  @override
  Future<String> stamp(Approval approval) async {
    if (cancels) throw const PasskeyCancelled();
    stamps++;
    return 'stamp';
  }
}

void main() {
  group('EarnOverview', () {
    test('reads GET /earn, best rate first', () {
      final read = EarnRemoteDataSource.overviewFrom({
        'enabled': true,
        'balance_usd': '250.04',
        'earned_usd': '0.04',
        'apy': '0.0838',
        'per_day_usd': '0.05',
        'products': [
          {
            'id': 'jupiter',
            'name': 'Jupiter Lend',
            'description': 'x',
            'apy': '0.0303',
            'supply_apy': '0.0276',
            'rewards_apy': '0.0027',
            'balance_usd': '0.00',
            'balance_known': true,
          },
          {
            'id': 'kamino',
            'name': 'Kamino',
            'description': 'y',
            'apy': '0.0838',
            'supply_apy': '0.0838',
            'rewards_apy': '0.0000',
            'balance_usd': '250.04',
            'balance_known': false,
          },
        ],
      });
      expect(read.balanceCents, 25004);
      expect(read.earnedCents, 4);
      expect(read.hasMoney, isTrue);
      expect(read.sorted.map((p) => p.id), ['kamino', 'jupiter']);
      expect(read.bestApy, '0.0838');
      expect(read.withMoney.map((p) => p.id), ['kamino']);
      expect(read.products.last.balanceKnown, isFalse);
    });

    test('rates read as percent, and a year earns about the rate', () {
      expect(EarnRate.percent('0.0838'), '8.38%');
      expect(EarnRate.percent('0.0303'), '3.03%');
      expect(EarnRate.yearlyCents(500, 0.0838), 41);
    });

    test('money already in keeps Earn open even once it is closed to the account', () {
      expect(sampleOverview(enabled: false).isOpen, isTrue);
      expect(sampleOverview(enabled: false, empty: true).isOpen, isFalse);
    });

    test('the send states read from GET /money/sends', () {
      expect(SendProgress.read('confirmed'), SendProgress.confirmed);
      expect(SendProgress.read('failed'), SendProgress.failed);
      expect(SendProgress.read('submitted'), SendProgress.pending);
    });
  });

  group('EarnCubit', () {
    blocTest<EarnCubit, EarnState>(
      'loads the overview and what can be put in',
      build: () => EarnCubit(earn: FakeEarn(), balances: FakeBalances('50.019'), now: () => DateTime(2026, 12, 19)),
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.overview, FakeEarn.earnOverview);
        expect(cubit.state.spendableCents, 5001);
        expect(cubit.state.isOpen, isTrue);
        expect(cubit.state.failed, isFalse);
      },
    );

    test('only a first load that fails says so; later ones keep the figures', () async {
      final earn = FakeEarn()..overviewFails = true;
      final cubit = EarnCubit(earn: earn, balances: FakeBalances());
      await cubit.load();
      expect(cubit.state.failed, isTrue);
      earn.overviewFails = false;
      await cubit.load();
      earn.overviewFails = true;
      await cubit.load();
      expect(cubit.state.failed, isFalse);
      expect(cubit.state.overview, isNotNull);
    });

    test('money goes in at the best rate and comes out of the lender holding the most', () async {
      final cubit = EarnCubit(earn: FakeEarn(), balances: FakeBalances());
      await cubit.load();
      expect(cubit.startingProduct(EarnDirection.into)!.id, 'kamino');
      expect(cubit.startingProduct(EarnDirection.out)!.id, 'kamino');
      expect(cubit.choices(EarnDirection.into), hasLength(2));
      expect(cubit.choices(EarnDirection.out), hasLength(1));
      expect(cubit.startingProduct(EarnDirection.into, picked: jupiter), jupiter);
    });

    test('less than a cent to put in means adding money first', () async {
      final cubit = EarnCubit(earn: FakeEarn(), balances: FakeBalances('0.00'));
      await cubit.load();
      expect(cubit.state.hasNothingToAdd, isTrue);
    });
  });

  group('EarnMoveCubit', () {
    EarnMoveCubit cubit(
      FakeEarn earn, {
      EarnDirection direction = EarnDirection.into,
      _Stamper? stamper,
      EarnProduct product = kamino,
    }) => EarnMoveCubit(
      product: product,
      direction: direction,
      choices: const [kamino, jupiter],
      availableCents: 5000,
      earn: earn,
      balances: FakeBalances(),
      signer: PasskeySendSigner(stamper ?? _Stamper()),
      pollInterval: Duration.zero,
      newKey: () => 'key',
    );

    test('typing keeps dollars and cents, and says what it earns a year', () {
      final move = cubit(FakeEarn())
        ..type('5')
        ..type('.')
        ..type('5')
        ..type('0')
        ..type('1');
      expect(move.state.amount, '5.50');
      expect(move.state.yearlyCents, 46);
      move.delete();
      expect(move.state.amount, '5.5');
    });

    test('more than there is cannot move', () {
      final move = cubit(FakeEarn())
        ..type('6')
        ..type('0');
      expect(move.state.isOverAvailable, isTrue);
      expect(move.state.canMove, isFalse);
    });

    test('use all puts in everything there is, shown to the cent', () {
      final move = cubit(FakeEarn())..useAll();
      expect(move.state.amount, '50');
      expect(move.state.everything, isFalse);
    });

    test('taking out, use all takes everything, fractions too', () async {
      final earn = FakeEarn();
      final move = cubit(earn, direction: EarnDirection.out)..useAll();
      expect(move.state.availableCents, 25004);
      expect(move.state.amount, '250.04');
      expect(move.state.everything, isTrue);
      await move.move();
      expect(earn.drafts.single['all'], isTrue);
      expect(move.state.stage, EarnMoveStage.done);
    });

    test('switching lender to take out shows what that one holds', () {
      final move = cubit(FakeEarn(), direction: EarnDirection.out)..choose(jupiter);
      expect(move.state.product, jupiter);
      expect(move.state.availableCents, 0);
    });

    test('a move is drafted, approved once, then followed until it lands', () async {
      final earn = FakeEarn(progress: [SendProgress.pending, SendProgress.pending, SendProgress.confirmed]);
      final move = cubit(earn)
        ..type('2')
        ..type('5');
      await move.move();
      expect(earn.drafts.single, {'product': 'kamino', 'direction': EarnDirection.into, 'cents': 2500, 'all': false});
      expect(earn.approvals, ['sos_earn']);
      expect(earn.keys, everyElement('key'));
      expect(earn.looks, 3);
      expect(move.state.stage, EarnMoveStage.done);
      expect(move.state.movedCents, 2500);
      expect(move.state.isWorking, isFalse);
    });

    test('a move the network refuses shows that nothing moved', () async {
      final move = cubit(FakeEarn(progress: [SendProgress.failed]))..type('5');
      await move.move();
      expect(move.state.stage, EarnMoveStage.failed);
    });

    test('a refused approval fails the move', () async {
      final move = cubit(FakeEarn(outcome: DollarSendState.failed))..type('5');
      await move.move();
      expect(move.state.stage, EarnMoveStage.failed);
    });

    test("the server's words are shown when the draft is refused", () async {
      final move = cubit(
        FakeEarn(draftFailure: const ServerFailure('You have \$3.00.', status: 422, code: 'insufficient_balance')),
      )..type('5');
      await move.move();
      expect(move.state.problem, 'You have \$3.00.');
      expect(move.state.stage, EarnMoveStage.amount);
    });

    test('offline before approval: nothing moved', () async {
      final move = cubit(FakeEarn(draftFailure: const OfflineFailure()))..type('5');
      await move.move();
      expect(move.state.problem, EarnMoveCubit.nothingMoved);
    });

    test('a lost answer after approval never promises nothing moved', () async {
      final move = cubit(FakeEarn(approveFailure: const OfflineFailure()))..type('5');
      await move.move();
      expect(move.state.problem, EarnMoveCubit.lostConnection);
    });

    test('an approval that ran out is renewed and signed once more', () async {
      final earn = FakeEarn(approveFailure: const ServerFailure('Expired', status: 409, code: EarnMoveCubit.expired));
      final stamper = _Stamper();
      final move = cubit(earn, stamper: stamper)..type('5');
      await move.move();
      expect(earn.renewed, 1);
      expect(stamper.stamps, 2);
      expect(move.state.stage, EarnMoveStage.done);
    });

    test('saying no to the fingerprint or passkey moves nothing and says nothing', () async {
      final earn = FakeEarn();
      final move = cubit(earn, stamper: _Stamper(cancels: true))..type('5');
      await move.move();
      expect(earn.approvals, isEmpty);
      expect(move.state.problem, isNull);
      expect(move.state.isWorking, isFalse);
      expect(move.state.stage, EarnMoveStage.amount);
    });

    test('a slow move says so and can be closed', () async {
      final earn = FakeEarn(
        progress: [...List.filled(EarnMoveCubit.slowAfter + 1, SendProgress.pending), SendProgress.confirmed],
      );
      final move = cubit(earn)..type('5');
      await move.move();
      expect(move.state.isSlow, isTrue);
      expect(move.state.stage, EarnMoveStage.done);
    });
  });
}
