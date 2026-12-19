import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/api_exception.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/features/receive/data/datasources/deposit_remote_data_source.dart';
import 'package:fliq/features/receive/data/datasources/wallet_remote_data_source.dart';
import 'package:fliq/features/receive/domain/entities/deposit_address.dart';
import 'package:fliq/features/receive/domain/entities/deposit_source.dart';
import 'package:fliq/features/receive/domain/entities/deposit_status.dart';
import 'package:fliq/features/receive/domain/entities/money_wallet.dart';
import 'package:fliq/features/receive/domain/repositories/deposit_repository.dart';
import 'package:fliq/features/receive/domain/repositories/wallet_repository.dart';
import 'package:fliq/features/receive/presentation/cubit/receive_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

class _Wallets extends Mock implements WalletRepository {}

class _Deposits extends Mock implements DepositRepository {}

void main() {
  const wallet = MoneyWallet(address: 'TestAddress111', balance: '0.00', canReceive: true);
  final now = DateTime.utc(2026, 12, 19, 12);
  const base = DepositSource(tokenId: 'usdc', chainId: 'base', group: DepositGroup.dollars, minimum: '1');
  const tron = DepositSource(
    tokenId: 'usdt',
    chainId: 'tron',
    group: DepositGroup.dollars,
    minimum: '110',
    etaSeconds: 60,
  );
  const ethereum = DepositSource(
    tokenId: 'usdc',
    chainId: 'ethereum',
    group: DepositGroup.dollars,
    minimum: '1',
    etaSeconds: 90,
  );
  const sol = DepositSource(tokenId: 'sol', chainId: 'solana', group: DepositGroup.coins, minimum: '0.03');
  const solanaUsdc = DepositSource(tokenId: 'usdc', chainId: 'solana', group: DepositGroup.dollars, minimum: '1');
  final deposit = DepositAddress(
    source: base,
    depositId: 'dep_1',
    address: '0xTestAddress',
    minimum: '1',
    fee: '0.12',
    reservedUntil: now.add(const Duration(minutes: 10)),
    etaSeconds: 35,
  );
  final depositJson = {
    'deposit_id': 'dep_1',
    'state': 'waiting',
    'token': 'usdc',
    'chain': 'base',
    'address': '0xTestAddress',
    'memo': null,
    'used': false,
    'minimum': '1',
    'fee': '0.12',
    'eta_seconds': 35,
    'reserved_until': '2026-12-19T12:10:00.000Z',
    'received': null,
    'landed': null,
    'seen_at': null,
    'bridging_at': null,
  };

  group('reading the API', () {
    test('reads the wallet', () {
      expect(
        WalletRemoteDataSource.read({'address': 'TestAddress111', 'balance': '0.00', 'can_receive': true}),
        wallet,
      );
    });

    test('reads sources and skips groups it does not know', () {
      final read = DepositRemoteDataSource.readSource({
        'token': 'usdt',
        'chain': 'tron',
        'group': 'dollars',
        'minimum': '110',
        'eta_seconds': 60,
        'direct': false,
        'available': true,
        'address': null,
      });
      expect(read, tron);
      expect(DepositRemoteDataSource.readSource({'group': 'stocks'}), isNull);
    });

    test('reads a reserved address and its status', () {
      expect(DepositRemoteDataSource.readAddress(depositJson, base), deposit);
      final status = DepositRemoteDataSource.readStatus({
        ...depositJson,
        'state': 'bridging',
        'used': true,
        'received': '25.00',
        'seen_at': '2026-12-19T12:01:00.000Z',
      });
      expect(status.stage, DepositStage.bridging);
      expect(status.received, '25.00');
      expect(status.addressUsedUp, isTrue);
    });

    ApiClient api(Future<http.Response> Function(http.Request request) answer) => ApiClient(
      http: MockClient(answer),
      sessions: MemorySessionStore(
        SessionTokens(accessToken: 'a1', refreshToken: 'r1', expiresAt: DateTime.now().add(const Duration(hours: 1))),
      ),
      baseUrl: 'https://api.test',
    );

    test('reserves for the dollar wallet and asks again with a new key after a 409', () async {
      final keys = <String>[];
      final bodies = <Object?>[];
      final client = api((request) async {
        keys.add(request.headers['Idempotency-Key']!);
        bodies.add(jsonDecode(request.body));
        if (keys.length == 1) return http.Response('{"error":{"code":"conflict","message":"Used"}}', 409);
        return http.Response(jsonEncode(depositJson), 201);
      });

      final reserved = await DepositRemoteDataSource(client).reserve(base);

      expect(reserved, deposit);
      expect(keys, hasLength(2));
      expect(keys.first, isNot(keys.last));
      expect(bodies.first, {'token': 'usdc', 'chain': 'base', 'amount': '1', 'to': 'wallet'});
    });

    test('passes a refusal straight on', () async {
      var calls = 0;
      final client = api((request) async {
        calls++;
        return http.Response('{"error":{"code":"unavailable","message":"Base is not available right now."}}', 503);
      });

      await expectLater(
        DepositRemoteDataSource(client, retryAfter: Duration.zero).reserve(base),
        throwsA(isA<ApiException>().having((error) => error.status, 'status', 503)),
      );
      expect(calls, 3);
    });

    test('reads the networks list', () async {
      final client = api(
        (request) async => http.Response(
          jsonEncode({
            'sources': [
              {
                'token': 'usdc',
                'chain': 'base',
                'group': 'dollars',
                'minimum': '1',
                'eta_seconds': 35,
                'direct': false,
                'available': true,
                'address': null,
              },
            ],
          }),
          200,
        ),
      );

      expect(await DepositRemoteDataSource(client).sources(), [base]);
    });
  });

  group('deposit words', () {
    test('names chains and times the way the iPhone does', () {
      expect(
        const DepositSource(tokenId: 'usdt', chainId: 'bnb', group: DepositGroup.dollars).chain,
        'BNB Smart Chain',
      );
      expect(base.chain, 'Base');
      expect(base.eta, '~35s');
      expect(ethereum.eta, '~2 min');
      expect(const DepositSource(tokenId: 'usdc', chainId: 'monad', group: DepositGroup.dollars).chainLogo, isNull);
    });

    test('an address is used up once anything reached it', () {
      expect(const DepositStatus(stage: DepositStage.waiting).addressUsedUp, isFalse);
      expect(const DepositStatus(stage: DepositStage.expired).addressUsedUp, isFalse);
      expect(const DepositStatus(stage: DepositStage.seen).addressUsedUp, isTrue);
      expect(const DepositStatus(stage: DepositStage.waiting, reportedUsed: true).addressUsedUp, isTrue);
      expect(DepositStage.underpaid.isNotComing, isTrue);
      expect(DepositStage.underpaid.isFinal, isFalse);
      expect(DepositStage.refunded.isFinal, isTrue);
    });
  });

  group('ReceiveState', () {
    test('lists dollar networks, Solana first, then USDC, then fastest', () {
      final state = ReceiveState(
        now: now,
        sources: [
          tron,
          ethereum,
          base,
          sol,
          solanaUsdc,
          const DepositSource(tokenId: 'usdt', chainId: 'polygon', group: DepositGroup.dollars, available: false),
        ],
      );
      expect(state.networks, [DepositSource.solana, base, ethereum, tron]);
    });

    test('Solana shows the wallet itself, with no minimum or fee', () {
      final state = ReceiveState(now: now, wallet: wallet);
      expect(state.address, 'TestAddress111');
      expect(state.minimum, 'None');
      expect(state.fee, 'Zero');
      expect(state.note, "Only USDC on Solana to this address. Anything else sent here can't be recovered.");
    });

    test('another network shows its address, minimum, fee and window', () {
      final state = ReceiveState(now: now, wallet: wallet, source: base, deposit: deposit);
      expect(state.address, '0xTestAddress');
      expect(state.minimum, '1.00 USDC');
      expect(state.fee, r'About $0.12');
      expect(state.arrivesIn, 'about 35s');
      expect(state.note, startsWith('Send USDC on Base once within 10 min.'));
    });

    test('closes the address once its window runs out or it took a transfer', () {
      final expired = ReceiveState(
        now: now.add(const Duration(minutes: 11)),
        wallet: wallet,
        source: base,
        deposit: deposit,
      );
      expect(expired.addressClosed, isTrue);
      expect(expired.address, isNull);

      final used = ReceiveState(
        now: now,
        wallet: wallet,
        source: base,
        deposit: deposit,
        status: const DepositStatus(stage: DepositStage.seen, received: '25.00'),
      );
      expect(used.address, isNull);
      expect(used.landing, '24.88');
      expect(used.arrival, 'Arriving. It lands in about 35s.');
    });
  });

  group('ReceiveCubit', () {
    late _Wallets wallets;
    late _Deposits deposits;

    setUpAll(() {
      registerFallbackValue(base);
      registerFallbackValue(deposit);
    });

    setUp(() {
      wallets = _Wallets();
      deposits = _Deposits();
    });

    ReceiveCubit cubit() => ReceiveCubit(wallets, deposits, pollEvery: const Duration(hours: 1), clock: () => now);

    blocTest<ReceiveCubit, ReceiveState>(
      'loads the wallet and the networks together',
      setUp: () {
        when(() => wallets.wallet()).thenAnswer((_) async => const Ok(wallet));
        when(() => deposits.sources()).thenAnswer((_) async => const Ok([base]));
      },
      build: cubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        ReceiveState(now: now),
        ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet, sources: const [base]),
      ],
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'still shows the Solana address without the networks',
      setUp: () {
        when(() => wallets.wallet()).thenAnswer((_) async => const Ok(wallet));
        when(() => deposits.sources()).thenAnswer((_) async => const Err(OfflineFailure()));
      },
      build: cubit,
      act: (cubit) => cubit.load(),
      expect: () => [ReceiveState(now: now), ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet)],
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'says when the wallet cannot load',
      setUp: () {
        when(() => wallets.wallet()).thenAnswer((_) async => const Err(ServerFailure('Not found', status: 404)));
        when(() => deposits.sources()).thenAnswer((_) async => const Ok([]));
      },
      build: cubit,
      act: (cubit) => cubit.load(),
      expect: () => [ReceiveState(now: now), ReceiveState(now: now, load: ReceiveLoad.failed)],
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'reserves an address for the picked network',
      setUp: () => when(() => deposits.reserve(base)).thenAnswer((_) async => Ok(deposit)),
      build: cubit,
      seed: () => ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet),
      act: (cubit) => cubit.pick(base),
      expect: () => [
        ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet, source: base, isReserving: true),
        ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet, source: base, deposit: deposit),
      ],
    );

    blocTest<ReceiveCubit, ReceiveState>(
      "shows the server's reason when a network is refused",
      setUp: () =>
          when(() => deposits.reserve(base))
              .thenAnswer((_) async => const Err(ServerFailure('Base is not available right now.', status: 503))),
      build: cubit,
      seed: () => ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet),
      act: (cubit) => cubit.pick(base),
      skip: 1,
      expect: () => [
        ReceiveState(
          now: now,
          load: ReceiveLoad.ready,
          wallet: wallet,
          source: base,
          problem: 'Base is not available right now.',
        ),
      ],
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'says it plainly when it is offline',
      setUp: () => when(() => deposits.reserve(base)).thenAnswer((_) async => const Err(OfflineFailure())),
      build: cubit,
      seed: () => ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet),
      act: (cubit) => cubit.pick(base),
      skip: 1,
      verify: (cubit) => expect(
        cubit.state.problem,
        "We couldn't get an address on Base just now. Try again, or pick another network.",
      ),
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'opens Arriving once the transfer is seen, and only once',
      setUp: () =>
          when(() => deposits.status(deposit))
              .thenAnswer((_) async => const Ok(DepositStatus(stage: DepositStage.seen, received: '25.00'))),
      build: cubit,
      seed: () => ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet, source: base, deposit: deposit),
      act: (cubit) async {
        await cubit.tick();
        cubit.backToAddress();
        await cubit.tick();
      },
      verify: (cubit) {
        expect(cubit.state.arriving, isFalse);
        expect(cubit.state.status?.stage, DepositStage.seen);
      },
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'stops reading once the deposit is final',
      setUp: () =>
          when(() => deposits.status(deposit))
              .thenAnswer((_) async => const Ok(DepositStatus(stage: DepositStage.landed, landed: '24.88'))),
      build: cubit,
      seed: () => ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet, source: base, deposit: deposit),
      act: (cubit) async {
        await cubit.tick();
        await cubit.tick();
      },
      verify: (cubit) {
        verify(() => deposits.status(deposit)).called(1);
        expect(cubit.state.arriving, isTrue);
        expect(cubit.state.landing, '24.88');
      },
    );

    blocTest<ReceiveCubit, ReceiveState>(
      'drops an address that arrives after another network was picked',
      setUp: () {
        when(() => deposits.reserve(base)).thenAnswer((_) async => Ok(deposit));
      },
      build: cubit,
      seed: () => ReceiveState(now: now, load: ReceiveLoad.ready, wallet: wallet),
      act: (cubit) async {
        final reserving = cubit.pick(base);
        await cubit.pick(DepositSource.solana);
        await reserving;
      },
      verify: (cubit) {
        expect(cubit.state.isSolana, isTrue);
        expect(cubit.state.deposit, isNull);
        expect(cubit.state.address, 'TestAddress111');
      },
    );
  });
}
