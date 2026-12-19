import 'package:fake_async/fake_async.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/widgets/coins/coin.dart';
import 'package:fliq/core/widgets/coins/coin_dance.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_line.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/repositories/cash_out_repository.dart';
import 'package:fliq/features/flight/domain/flight_trip.dart';
import 'package:fliq/features/flight/presentation/cubit/flight_cubit.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _CashOuts extends Mock implements CashOutRepository {}

ActivityLine _line(
  ActivityKind kind, {
  String status = 'pending',
  String id = 'act_sco_1',
  String usd = '20.00',
  DateTime? at,
  int? naira,
}) => ActivityLine.of(
  ActivityItem(
    id: id,
    kind: kind,
    status: status,
    at: at ?? DateTime(2026, 12, 19, 10),
    partyName: 'Tunde Bello',
    usd: usd,
    nairaAmount: naira,
    institution: kind == ActivityKind.payout ? 'GTBank' : null,
    last4: kind == ActivityKind.payout ? '1234' : null,
  ),
);

FlightTrip _trip({String? key}) => FlightTrip(
  to: 'Tunde Bello',
  amount: '₦29,954',
  dollars: 20,
  arriving: 29954,
  symbol: '₦',
  decimals: 0,
  coin: naira,
  place: const FlightPlace(name: 'GTBank', logoKey: 'gtbank', holder: 'Tunde Bello', detail: '•••• 1234'),
  key: key,
);

void main() {
  late _CashOuts cashOuts;
  var now = DateTime(2026, 12, 19, 10);

  setUp(() {
    cashOuts = _CashOuts();
    now = DateTime(2026, 12, 19, 10);
  });

  FlightCubit flight() => FlightCubit(cashOuts, clock: () => now, pollEvery: const Duration(seconds: 1));

  /// A flight whose clock moves with fake time.
  FlightCubit timed(FakeAsync async) {
    final start = now;
    return FlightCubit(cashOuts, clock: () => start.add(async.elapsed), pollEvery: const Duration(seconds: 1));
  }

  group('the coins', () {
    test('six coins, and the last one is left spinning once it is ready', () {
      const dance = CoinDance(size: Size(393, 852));
      expect(dance.coins(0.2, from: usdc, to: naira), hasLength(1));
      expect(CoinDance.lifted(CoinDance.gathers), CoinDance.count);
      expect(CoinDance.landed(CoinDance.drops), CoinDance.count);
      final end = dance.coins(CoinDance.ready + 0.5, from: usdc, to: naira);
      expect(end, hasLength(1));
      expect(end.single.back, usdc);
      expect(end.single.yaw, isNot(0));
    });

    test('the last coin lands on the pill', () {
      const dance = CoinDance(size: Size(393, 852));
      const pill = Rect.fromLTWH(100, 60, 20, 20);
      final coin = dance.leavingCoin(1, spinning: 0, pill: pill, from: usdc, to: naira);
      expect(coin.center, pill.center);
      expect(coin.radius, closeTo(10, 0.01));
    });
  });

  group('a send made now', () {
    test('flies, covers, then hands over to Home once the send is taken', () {
      fakeAsync((async) {
        final cubit = timed(async);
        final trip = _trip();
        cubit.begin(trip);
        expect(cubit.state.stage, FlightStage.flying);
        expect(cubit.state.isCovering, isTrue);
        expect(cubit.state.isOnHome, isFalse);
        cubit.accept(trip.id, key: 'sco_1');
        async.elapse(FlightCubit.coversAfter);
        expect(cubit.state.isOnHome, isTrue);
        expect(cubit.state.trip?.key, 'sco_1');
        async.elapse(const Duration(milliseconds: 3900));
        expect(cubit.state.stage, FlightStage.flying);
        async.elapse(const Duration(milliseconds: 500));
        expect(cubit.state.stage, FlightStage.leaving);
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state.stage, FlightStage.home);
        expect(cubit.state.title(), 'Sending ₦29,954');
        cubit.close();
      });
    });

    test('a tap goes straight to Home', () {
      fakeAsync((async) {
        final cubit = timed(async);
        final trip = _trip();
        cubit
          ..begin(trip)
          ..skip()
          ..accept(trip.id);
        async.elapse(const Duration(milliseconds: 800));
        expect(cubit.state.stage, FlightStage.home);
        cubit.close();
      });
    });

    test('a refused send leaves nothing behind', () {
      final cubit = flight();
      final trip = _trip();
      cubit
        ..begin(trip)
        ..cancel(trip.id);
      expect(cubit.state.trip, isNull);
      expect(cubit.state.isCovering, isFalse);
      cubit.close();
    });

    test('says Sent only once the bank is paid, after showing Sending a moment', () {
      fakeAsync((async) {
        var paid = false;
        when(() => cashOuts.cashOut('coo_1')).thenAnswer(
          (_) async => Ok(CashOut(id: 'coo_1', stage: paid ? CashOutStage.settled : CashOutStage.payingOut)),
        );
        final cubit = flight();
        final trip = _trip();
        cubit.begin(trip, animated: false);
        cubit.accept(trip.id, key: 'coo_1');
        async.flushMicrotasks();
        cubit.follow('coo_1');
        async.elapse(const Duration(seconds: 3));
        expect(cubit.state.outcome, FlightOutcome.moving);
        paid = true;
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state.outcome, FlightOutcome.moving);
        async.elapse(FlightCubit.showsSendingFor);
        expect(cubit.state.outcome, FlightOutcome.sent);
        expect(cubit.state.title(), 'Sent ₦29,954');
        expect(cubit.state.title(hidesAmount: true), 'Sent');
        cubit.close();
      });
    });

    test('money that came back says so', () {
      fakeAsync((async) {
        when(() => cashOuts.cashOut('coo_1'))
            .thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.refunded)));
        final cubit = flight();
        final trip = _trip();
        cubit.begin(trip, animated: false);
        cubit.accept(trip.id, key: 'coo_1');
        cubit.follow('coo_1');
        async.elapse(const Duration(seconds: 3));
        expect(cubit.state.title(), 'Sent back to you');
        cubit.close();
      });
    });
  });

  group('what Activity knows', () {
    test('picks up a cash-out still on its way, and hides its card', () {
      final cubit = flight();
      final line = _line(ActivityKind.payout, naira: 29954);
      cubit.sync([line], now: now);
      expect(cubit.state.isOnHome, isTrue);
      expect(cubit.shows(line), isTrue);
      expect(cubit.state.title(), startsWith('Sending '));
      cubit.close();
    });

    test('money on its way in says Receiving, then Received when it lands', () {
      fakeAsync((async) {
        final cubit = flight();
        cubit.sync([_line(ActivityKind.deposit, id: 'act_dep_1')], now: now);
        expect(cubit.state.title(), r'Receiving $20.00');
        cubit.sync([_line(ActivityKind.deposit, id: 'act_dep_1', status: 'received')], now: now);
        async.elapse(FlightCubit.showsSendingFor);
        expect(cubit.state.title(), r'Received $20.00');
        cubit.dismiss();
        cubit.sync([_line(ActivityKind.deposit, id: 'act_dep_1', status: 'received')], now: now);
        expect(cubit.state.trip, isNull);
        cubit.close();
      });
    });

    test('something a day old is not on its way any more', () {
      final cubit = flight();
      cubit.sync([_line(ActivityKind.payout, at: now.subtract(const Duration(hours: 25)))], now: now);
      expect(cubit.state.trip, isNull);
      cubit.close();
    });

    test('signing out forgets it all', () {
      final cubit = flight();
      cubit
        ..sync([_line(ActivityKind.payout)], now: now)
        ..forget();
      expect(cubit.state.trip, isNull);
      cubit.close();
    });
  });
}
