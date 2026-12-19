import 'dart:convert';

import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/features/limits/data/datasources/limits_remote_data_source.dart';
import 'package:fliq/features/limits/data/repositories/limits_repository_impl.dart';
import 'package:fliq/features/limits/domain/entities/limits.dart';
import 'package:fliq/features/limits/domain/repositories/limits_repository.dart';
import 'package:fliq/features/limits/presentation/cubit/daily_limit_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

import '../lock/lock_fakes.dart';

class _Limits extends Mock implements LimitsRepository {}

const limit500 = Limits(limitCents: 50000, spentCents: 12000, remainingCents: 38000);
const noLimit = Limits(limitCents: null, spentCents: 0, remainingCents: null);

Map<String, Object?> limitsJson({Object? pending}) => {
  'daily_limit': '500.000000',
  'spent_today': '120.000000',
  'remaining': '380.000000',
  'pending': pending,
};

void main() {
  group('reading and writing the API', () {
    final requests = <http.Request>[];
    ApiClient api(Object body, {int status = 200}) => ApiClient(
      http: MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
      }),
      sessions: MemorySessionStore(
        SessionTokens(accessToken: 'a1', refreshToken: 'r1', expiresAt: DateTime.now().add(const Duration(hours: 1))),
      ),
      baseUrl: 'https://api.test',
    );

    setUp(requests.clear);

    test('reads the limit in cents, with a raise that is waiting', () async {
      final repository = LimitsRepositoryImpl(
        LimitsRemoteDataSource(
          api(limitsJson(pending: {'daily_limit': '1000.000000', 'effective_at': '2026-12-20T09:00:00.000Z'})),
        ),
      );

      final limits = (await repository.limits() as Ok<Limits>).value;

      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/me/limits');
      expect(limits.limitCents, 50000);
      expect(limits.spentCents, 12000);
      expect(limits.remainingCents, 38000);
      expect(limits.pending, PendingLimit(limitCents: 100000, effectiveAt: DateTime.utc(2026, 12, 20, 9)));
    });

    test('a pending removal has no amount, and no limit reads as null', () {
      final limits = LimitsRemoteDataSource.read({
        'daily_limit': null,
        'spent_today': '0.000000',
        'remaining': null,
        'pending': {'daily_limit': null, 'effective_at': '2026-12-20T09:00:00.000Z'},
      });

      expect(limits.limitCents, isNull);
      expect(limits.remainingCents, isNull);
      expect(limits.pending!.limitCents, isNull);
    });

    test('sets the limit as dollars with two decimals', () async {
      final repository = LimitsRepositoryImpl(LimitsRemoteDataSource(api(limitsJson())));

      await repository.setDailyLimit(25050);

      expect(requests.single.method, 'PUT');
      expect(requests.single.url.path, '/me/limits');
      expect(jsonDecode(requests.single.body), {'daily_limit': '250.50'});
    });

    test('removing the limit sends null, not nothing', () async {
      final repository = LimitsRepositoryImpl(LimitsRemoteDataSource(api(limitsJson())));

      await repository.setDailyLimit(null);

      expect(requests.single.body, '{"daily_limit":null}');
    });

    test('cancels a waiting change', () async {
      final repository = LimitsRepositoryImpl(LimitsRemoteDataSource(api(limitsJson())));

      await repository.cancelPending();

      expect(requests.single.method, 'DELETE');
      expect(requests.single.url.path, '/me/limits/pending');
    });

    test('a refused change comes back as the server says it', () async {
      final repository = LimitsRepositoryImpl(
        LimitsRemoteDataSource(
          api({
            'error': {'code': 'invalid_request', 'message': 'daily_limit must be a dollar amount'},
          }, status: 400),
        ),
      );

      final changed = await repository.setDailyLimit(1);

      expect(
        (changed as Err<Limits>).failure,
        const ServerFailure('daily_limit must be a dollar amount', status: 400, code: 'invalid_request'),
      );
    });
  });

  group('Limits', () {
    test('used fraction is spent over the limit, capped at one, and zero with no limit', () {
      expect(limit500.usedFraction, closeTo(0.24, 0.0001));
      expect(const Limits(limitCents: 100, spentCents: 500, remainingCents: 0).usedFraction, 1);
      expect(noLimit.usedFraction, 0);
    });

    test('only a higher limit than the one in force is a raise', () {
      expect(limit500.isRaise(50001), isTrue);
      expect(limit500.isRaise(50000), isFalse);
      expect(limit500.isRaise(100), isFalse);
      expect(noLimit.isRaise(100000), isFalse);
    });
  });

  group('DailyLimitCubit', () {
    late _Limits limits;

    setUp(() {
      limits = _Limits();
      when(limits.limits).thenAnswer((_) async => const Ok(limit500));
    });

    test('loads the limit', () async {
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometricsThat());
      await cubit.load();

      expect(cubit.state.limits, limit500);
      expect(cubit.state.loaded, isTrue);
    });

    test('a failed first load says so, and a failed reload keeps the limit quietly', () async {
      when(limits.limits).thenAnswer((_) async => const Err(OfflineFailure()));
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometricsThat());
      await cubit.load();
      expect(cubit.state.message, DailyLimitCubit.couldNotLoad);

      when(limits.limits).thenAnswer((_) async => const Ok(limit500));
      await cubit.load();
      when(limits.limits).thenAnswer((_) async => const Err(OfflineFailure()));
      await cubit.load();
      expect(cubit.state.limits, limit500);
      expect(cubit.state.message, isNull);
    });

    test('typing the current limit cannot be saved, and a higher one reads as a raise', () async {
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometricsThat());
      await cubit.load();

      cubit.amountChanged('500');
      expect(cubit.state.canSave, isFalse);

      cubit.amountChanged('5000');
      expect(cubit.state.canSave, isTrue);
      expect(cubit.state.typedIsRaise, isTrue);

      cubit
        ..startEditing()
        ..amountChanged('100');
      expect(cubit.state.typedIsRaise, isFalse);
    });

    test('saving asks for the fingerprint or screen lock, then saves in cents', () async {
      final biometrics = biometricsThat();
      const lowered = Limits(limitCents: 10000, spentCents: 12000, remainingCents: 0);
      when(() => limits.setDailyLimit(10000)).thenAnswer((_) async => const Ok(lowered));
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometrics);
      await cubit.load();
      cubit.amountChanged('100');

      expect(await cubit.save(), isTrue);

      verify(() => biometrics.authenticate('Change your daily limit', allowDeviceCredential: true)).called(1);
      expect(cubit.state.limits, lowered);
    });

    test('saying no to the fingerprint changes nothing', () async {
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometricsThat(approves: false));
      await cubit.load();
      cubit.amountChanged('100');

      expect(await cubit.save(), isFalse);

      verifyNever(() => limits.setDailyLimit(any()));
      expect(cubit.state.limits, limit500);
    });

    test("a refused change shows the server's words, and offline says it didn't save", () async {
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometricsThat());
      await cubit.load();
      cubit.amountChanged('100');
      when(() => limits.setDailyLimit(10000))
          .thenAnswer((_) async => const Err(ServerFailure('Too big', status: 400, code: 'invalid_request')));
      expect(await cubit.save(), isFalse);
      expect(cubit.state.message, 'Too big');

      when(() => limits.setDailyLimit(10000)).thenAnswer((_) async => const Err(OfflineFailure()));
      expect(await cubit.save(), isFalse);
      expect(cubit.state.message, DailyLimitCubit.didNotSave);
      expect(cubit.state.isWorking, isFalse);
    });

    test('removing and cancelling each ask first', () async {
      final biometrics = biometricsThat();
      when(() => limits.setDailyLimit(null)).thenAnswer((_) async => const Ok(limit500));
      when(limits.cancelPending).thenAnswer((_) async => const Ok(limit500));
      final cubit = DailyLimitCubit(limits: limits, biometrics: biometrics);
      await cubit.load();

      expect(await cubit.remove(), isTrue);
      expect(await cubit.cancelPending(), isTrue);

      verify(() => biometrics.authenticate('Remove your daily limit', allowDeviceCredential: true)).called(1);
      verify(() => biometrics.authenticate('Cancel the change to your daily limit', allowDeviceCredential: true))
          .called(1);
    });
  });
}
