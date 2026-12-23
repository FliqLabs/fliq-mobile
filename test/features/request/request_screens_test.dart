import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:fliq/features/pay/domain/repositories/dollar_send_repository.dart';
import 'package:fliq/features/pay/presentation/cubit/pay_cubit.dart';
import 'package:fliq/features/request/domain/entities/pay_link.dart';
import 'package:fliq/features/request/domain/repositories/request_repository.dart';
import 'package:fliq/features/request/presentation/cubit/pay_link_cubit.dart';
import 'package:fliq/features/request/presentation/cubit/request_cubit.dart';
import 'package:fliq/features/request/presentation/cubit/requests_cubit.dart';
import 'package:fliq/features/request/presentation/screens/pay_link_screen.dart';
import 'package:fliq/features/request/presentation/screens/request_screen.dart';
import 'package:fliq/features/request/presentation/screens/requests_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'request_fixtures.dart';

class _Requests extends Mock implements RequestRepository {}

class _Sends extends Mock implements DollarSendRepository {}

class _Balances extends Mock implements BalanceRepository {}

class _Stamper extends Mock implements PasskeyStamper {}

class _Activity implements ActivityRepository {
  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) async => const Ok(ActivityPage(items: []));
  @override
  ActivityPage? get last => null;
  @override
  Future<ActivityPage?> remembered() async => null;
  @override
  Future<void> forget() async {}
}

void main() {
  late _Requests requests;

  setUpAll(() => registerFallbackValue(const PayLink(name: 'ada', code: 'ab12')));

  setUp(() => requests = _Requests());

  Future<void> show(WidgetTester tester, Widget screen, List<BlocProvider> providers) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: providers,
        child: MaterialApp(theme: AppTheme.dark, home: screen),
      ),
    );
    await tester.pump();
  }

  testWidgets('types an amount and makes a pay link to copy and share', (tester) async {
    when(
      () => requests.create(
        cents: any(named: 'cents'),
        note: any(named: 'note'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => Ok(open));
    final flow = RequestCubit(requests, pollEvery: const Duration(hours: 1));
    addTearDown(flow.close);
    await show(tester, const RequestScreen(), [BlocProvider<RequestCubit>.value(value: flow)]);

    expect(find.text('You ask for'), findsOneWidget);
    expect(find.text("What's it for?"), findsOneWidget);
    expect(find.byTooltip('Your requests'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(find.text('25'), findsOneWidget);

    // The watch timer starts outside fake time, so the test can end with the cubit's own close.
    await tester.runAsync(() async {
      await tester.tap(find.text('Make a pay link'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text('Waiting for payment'), findsOneWidget);
    expect(find.text('25.00'), findsOneWidget);
    expect(find.text('fliq.cash/pay/ada/ab12'), findsOneWidget);
    expect(find.text('Anyone can pay it from any chain. It lands in your balance as dollars.'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == 'Share link'),
      findsOneWidget,
    );

    await tester.tap(find.text('Copy link'));
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the make button waits for an amount', (tester) async {
    final flow = RequestCubit(requests, pollEvery: const Duration(hours: 1));
    addTearDown(flow.close);
    await show(tester, const RequestScreen(), [BlocProvider<RequestCubit>.value(value: flow)]);
    await tester.tap(find.text('Make a pay link'));
    await tester.pump();
    verifyNever(
      () => requests.create(
        cents: any(named: 'cents'),
        note: any(named: 'note'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('a paid request shows what landed and who paid', (tester) async {
    final flow = RequestCubit(requests, opened: paidRequest(), pollEvery: const Duration(hours: 1));
    addTearDown(flow.close);
    await show(tester, const RequestScreen(), [BlocProvider<RequestCubit>.value(value: flow)]);

    expect(find.text('Paid'), findsOneWidget);
    expect(find.text(r'$24.90 landed in your balance'), findsOneWidget);
    expect(find.text('from @tunde · USDC on base'), findsOneWidget);
    expect(find.textContaining('.near'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Copy link'), findsNothing);
  });

  testWidgets('cancels an open request after asking', (tester) async {
    when(() => requests.cancel('req_1')).thenAnswer((_) async => Ok(cancelledRequest()));
    final flow = RequestCubit(requests, opened: open, pollEvery: const Duration(hours: 1));
    addTearDown(flow.close);
    await show(tester, const RequestScreen(), [BlocProvider<RequestCubit>.value(value: flow)]);

    await tester.tap(find.text('Cancel request'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this request?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel request').last);
    await tester.pumpAndSettle();

    verify(() => requests.cancel('req_1')).called(1);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('This link no longer takes payments.'), findsOneWidget);
  });

  testWidgets('lists open requests first, with every status', (tester) async {
    when(requests.list).thenAnswer((_) async => Ok([paidRequest(), open, cancelledRequest()]));
    final list = RequestsCubit(requests);
    addTearDown(list.close);
    await list.load();
    await show(tester, const RequestsScreen(), [BlocProvider<RequestsCubit>.value(value: list)]);

    expect(find.text('Requests'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text(r'$25.00'), findsNWidgets(3));
    expect(tester.getTopLeft(find.text('Waiting')).dy, lessThan(tester.getTopLeft(find.text('Paid')).dy));
  });

  testWidgets('no requests offers to make one', (tester) async {
    when(requests.list).thenAnswer((_) async => const Ok([]));
    final list = RequestsCubit(requests);
    addTearDown(list.close);
    await list.load();
    await show(tester, const RequestsScreen(), [BlocProvider<RequestsCubit>.value(value: list)]);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.text('Request an amount'), findsOneWidget);
  });

  group('a pay link opened in the app', () {
    const person = PersonPayee(handle: 'ada');

    PayCubit pay() {
      final balances = _Balances();
      when(balances.balance)
          .thenAnswer((_) async => const Ok(DollarBalance(usd: '100', onTheWayUsd: '0', nairaPerDollar: 1500)));
      return PayCubit(payee: person, sends: _Sends(), balances: balances, signer: PasskeySendSigner(_Stamper()));
    }

    testWidgets('opens the chat with the person and fills in the amount', (tester) async {
      when(() => requests.public(any())).thenAnswer(
        (_) async => const Ok(PublicRequest(nearAccount: 'ada.fliq.near', amount: '12.5', note: '', state: 'open')),
      );
      final payCubit = pay();
      final link = PayLinkCubit(requests);
      addTearDown(payCubit.close);
      addTearDown(link.close);
      final activity = ActivityCubit(_Activity());
      addTearDown(activity.close);
      await show(tester, const PayLinkScreen(person: person), [
        BlocProvider<PayCubit>.value(value: payCubit),
        BlocProvider<PayLinkCubit>.value(value: link),
        BlocProvider<ActivityCubit>.value(value: activity),
      ]);
      expect(find.text('@ada'), findsWidgets);

      await link.open(
        const PayLink(name: 'ada', code: 'ab12'),
        me: 'tunde.fliq.near',
      );
      await tester.pump();
      expect(payCubit.state.amount, '12.50');
      expect(find.widgetWithText(TextField, '12.50'), findsOneWidget);
    });

    testWidgets('a paid request says so', (tester) async {
      when(() => requests.public(any())).thenAnswer(
        (_) async => const Ok(PublicRequest(nearAccount: 'ada.fliq.near', amount: '12', note: '', state: 'paid')),
      );
      final payCubit = pay();
      final link = PayLinkCubit(requests);
      addTearDown(payCubit.close);
      addTearDown(link.close);
      final activity = ActivityCubit(_Activity());
      addTearDown(activity.close);
      await show(tester, const PayLinkScreen(person: person), [
        BlocProvider<PayCubit>.value(value: payCubit),
        BlocProvider<PayLinkCubit>.value(value: link),
        BlocProvider<ActivityCubit>.value(value: activity),
      ]);
      await link.open(const PayLink(name: 'ada', code: 'ab12'));
      await tester.pumpAndSettle();
      expect(find.text('Payment request'), findsOneWidget);
      expect(find.text('This request has already been paid.'), findsOneWidget);
      expect(payCubit.state.amount, isEmpty);
    });

    test('whole dollars type without cents', () {
      expect(PayLinkScreen.typed('25'), '25');
      expect(PayLinkScreen.typed('25.000000'), '25');
      expect(PayLinkScreen.typed('12.5'), '12.50');
    });

    test('a link that does not exist is refused', () async {
      when(() => requests.public(any()))
          .thenAnswer((_) async => const Err(ServerFailure('No such request.', status: 404)));
      final link = PayLinkCubit(requests);
      await link.open(const PayLink(name: 'ada', code: 'zz99'));
      expect(link.state, const PayLinkProblem(PayLinkCubit.missing));
      await link.close();
    });
  });
}
