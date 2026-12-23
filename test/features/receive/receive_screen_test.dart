import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/receive/domain/entities/deposit_address.dart';
import 'package:fliq/features/receive/domain/entities/deposit_source.dart';
import 'package:fliq/features/receive/domain/entities/deposit_status.dart';
import 'package:fliq/features/receive/domain/entities/money_wallet.dart';
import 'package:fliq/features/receive/domain/repositories/deposit_repository.dart';
import 'package:fliq/features/receive/domain/repositories/wallet_repository.dart';
import 'package:fliq/features/receive/presentation/cubit/receive_cubit.dart';
import 'package:fliq/features/receive/presentation/screens/receive_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/inter_font.dart';

class _Wallets extends Mock implements WalletRepository {}

class _Deposits extends Mock implements DepositRepository {}

class _Auth extends Mock implements AuthRepository {}

void main() {
  setUpAll(loadInter);

  const wallet = MoneyWallet(address: 'SoLanaWa11etAddre55000000000000000000000001', balance: '0', canReceive: true);
  final start = DateTime.now();
  const base = DepositSource(tokenId: 'usdc', chainId: 'base', group: DepositGroup.dollars, minimum: '1');
  const ethereum = DepositSource(
    tokenId: 'usdc',
    chainId: 'ethereum',
    group: DepositGroup.dollars,
    minimum: '1',
    etaSeconds: 90,
  );
  final deposit = DepositAddress(
    source: base,
    depositId: 'dep_1',
    address: '0xBaseAddre55000000000000000000000000000001',
    minimum: '1',
    fee: '0.12',
    reservedUntil: start.add(const Duration(minutes: 10)),
    etaSeconds: 35,
  );

  late _Wallets wallets;
  late _Deposits deposits;
  late DateTime now;
  late ReceiveCubit receive;

  setUpAll(() {
    registerFallbackValue(base);
    registerFallbackValue(deposit);
  });

  setUp(() {
    now = start;
    wallets = _Wallets();
    deposits = _Deposits();
    when(() => wallets.wallet()).thenAnswer((_) async => const Ok(wallet));
    when(() => deposits.sources()).thenAnswer((_) async => const Ok([base, ethereum]));
    when(() => deposits.reserve(any())).thenAnswer((_) async => Ok(deposit));
    receive = ReceiveCubit(wallets, deposits, pollEvery: const Duration(hours: 1), clock: () => now);
  });

  tearDown(() => receive.close());

  Future<void> show(WidgetTester tester, [Future<void> Function()? drive]) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final auth = _Auth();
    when(() => auth.signedOut).thenAnswer((_) => const Stream.empty());
    final session = SessionCubit(auth)..signedIn(const User(id: 'usr_1', fliqName: 'ada.fliqaccount.near'));
    addTearDown(session.close);
    await tester.runAsync(() async {
      await receive.load();
      await drive?.call();
    });
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionCubit>.value(value: session),
          BlocProvider<ReceiveCubit>.value(value: receive),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: const ReceiveScreen()),
      ),
    );
    await tester.pump();
  }

  testWidgets("starts on the wallet's own address, with nothing to wait for", (tester) async {
    await show(tester);

    expect(find.text('Receive USDC'), findsOneWidget);
    expect(find.text('Solana network'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Zero'), findsOneWidget);
    expect(find.byTooltip('Share address'), findsOneWidget);

    await tester.tap(find.text('Copy address'));
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('picks another network from Choose network', (tester) async {
    await show(tester);

    await tester.tap(find.text('Solana network'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Choose network'), findsOneWidget);

    await tester.tap(find.text('Ethereum'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    verify(() => deposits.reserve(ethereum)).called(1);
  });

  testWidgets("shows another network's address with its minimum and fee", (tester) async {
    await show(tester, () => receive.pick(base));

    expect(find.text('Base network'), findsOneWidget);
    expect(find.text('1.00 USDC'), findsOneWidget);
    expect(find.text(r'About $0.12'), findsOneWidget);
    expect(find.textContaining('Send USDC on Base once within'), findsOneWidget);
  });

  testWidgets('a closed address is never shown, only a new one offered', (tester) async {
    when(() => deposits.status(any())).thenAnswer((_) async => const Ok(DepositStatus(stage: DepositStage.waiting)));
    await show(tester, () async {
      await receive.pick(base);
      now = start.add(const Duration(minutes: 11));
      await receive.tick();
    });

    expect(find.text('Closed'), findsOneWidget);
    expect(find.byTooltip('Share address'), findsNothing);
    await tester.tap(find.text('Get a new address'));
    await tester.pump();
    verify(() => deposits.reserve(base)).called(2);
  });

  testWidgets('says on the address screen that the transfer is arriving, and offers a new address', (tester) async {
    when(() => deposits.status(any()))
        .thenAnswer((_) async => Ok(DepositStatus(stage: DepositStage.bridging, received: '25.00', seenAt: start)));
    await show(tester, () async {
      await receive.pick(base);
      await receive.tick();
    });

    expect(find.text('Arriving. It lands in about 35s.'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Get a new address'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('says plainly when it is not coming', (tester) async {
    when(() => deposits.status(any()))
        .thenAnswer((_) async => Ok(DepositStatus(stage: DepositStage.underpaid, received: '0.50', seenAt: start)));
    await show(tester, () async {
      await receive.pick(base);
      await receive.tick();
    });

    expect(find.text("Less than the minimum arrived, so it's being returned."), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows the fliq handle on the address card, never the account under it', (tester) async {
    await show(tester);

    expect(find.text('@ada'), findsOneWidget);
    expect(find.textContaining('fliqaccount'), findsNothing);
    expect(find.text('Request an amount'), findsNothing);
    expect(find.textContaining('SoLana…'), findsOneWidget);
  });
}
