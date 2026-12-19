import 'dart:convert';

import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/features/recovery/data/datasources/recovery_remote_data_source.dart';
import 'package:fliq/features/recovery/data/repositories/recovery_repository_impl.dart';
import 'package:fliq/features/recovery/domain/entities/ago.dart';
import 'package:fliq/features/recovery/domain/entities/backup_status.dart';
import 'package:fliq/features/recovery/domain/entities/passkey.dart';
import 'package:fliq/features/recovery/domain/repositories/recovery_repository.dart';
import 'package:fliq/features/recovery/presentation/cubit/backup_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

class _Recovery extends Mock implements RecoveryRepository {}

final synced = Passkey(id: 'pk_1', transports: const ['internal', 'hybrid'], createdAt: DateTime.utc(2026, 12, 3));
final onPhone = Passkey(id: 'pk_2', transports: const ['internal'], createdAt: DateTime.utc(2026, 12, 1));

void main() {
  group('reading passkeys from the API', () {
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

    test('lists every passkey with its transports and dates', () async {
      final repository = RecoveryRepositoryImpl(
        RecoveryRemoteDataSource(
          api({
            'items': [
              {
                'passkey_id': 'pk_1',
                'transports': ['internal', 'hybrid'],
                'created_at': '2026-12-03T00:00:00.000Z',
                'last_used_at': '2026-12-18T10:00:00.000Z',
              },
              {
                'passkey_id': 'pk_2',
                'transports': <String>[],
                'created_at': '2026-12-01T00:00:00.000Z',
                'last_used_at': null,
              },
            ],
          }),
        ),
      );

      final passkeys = (await repository.passkeys() as Ok<List<Passkey>>).value;

      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/passkeys');
      expect(passkeys.map((passkey) => passkey.id), ['pk_1', 'pk_2']);
      expect(passkeys.first.syncs, isTrue);
      expect(passkeys.first.lastUsedAt, DateTime.utc(2026, 12, 18, 10));
      expect(passkeys.last.syncs, isFalse);
      expect(passkeys.last.lastUsedAt, isNull);
    });

    test('a refused read comes back as a failure, not an exception', () async {
      final repository = RecoveryRepositoryImpl(
        RecoveryRemoteDataSource(
          api({
            'error': {'code': 'internal', 'message': 'Try again'},
          }, status: 500),
        ),
      );

      final passkeys = await repository.passkeys();

      expect(passkeys, isA<Err<List<Passkey>>>());
    });
  });

  group('backup status', () {
    test('is on when any passkey syncs, and off when every passkey stays on this phone', () {
      expect(BackupStatus.of([onPhone, synced]), BackupStatus.backedUp);
      expect(BackupStatus.of([onPhone]), BackupStatus.notBackedUp);
      expect(BackupStatus.of(const []), BackupStatus.notBackedUp);
    });
  });

  group('BackupCubit', () {
    late _Recovery recovery;

    setUp(() => recovery = _Recovery());

    test('starts unknown, so nothing is guessed before the passkeys are read', () {
      final cubit = BackupCubit(recovery);
      expect(cubit.state.status, isNull);
      expect(cubit.state.loaded, isFalse);
    });

    test('reads the passkeys and says whether the account is backed up', () async {
      when(recovery.passkeys).thenAnswer((_) async => Ok([synced]));
      final cubit = BackupCubit(recovery);

      await cubit.load();

      expect(cubit.state.passkeys, [synced]);
      expect(cubit.state.status, BackupStatus.backedUp);
      expect(cubit.state.loaded, isTrue);
    });

    test('a failed read keeps what was shown instead of flipping the status', () async {
      when(recovery.passkeys).thenAnswer((_) async => Ok([synced]));
      final cubit = BackupCubit(recovery);
      await cubit.load();

      when(recovery.passkeys).thenAnswer((_) async => const Err(OfflineFailure()));
      await cubit.load();

      expect(cubit.state.status, BackupStatus.backedUp);
    });

    test('a failed first read is unknown, not "not backed up"', () async {
      when(recovery.passkeys).thenAnswer((_) async => const Err(OfflineFailure()));
      final cubit = BackupCubit(recovery);

      await cubit.load();

      expect(cubit.state.status, isNull);
      expect(cubit.state.loaded, isTrue);
    });
  });

  group('Ago', () {
    final now = DateTime(2026, 12, 19, 12);

    test('reads like the iPhone', () {
      expect(Ago.of(now.subtract(const Duration(seconds: 20)), now: now), 'now');
      expect(Ago.of(now.subtract(const Duration(minutes: 5)), now: now), '5 minutes ago');
      expect(Ago.of(now.subtract(const Duration(hours: 1)), now: now), '1 hour ago');
      expect(Ago.of(now.subtract(const Duration(days: 1)), now: now), 'yesterday');
      expect(Ago.of(now.subtract(const Duration(days: 3)), now: now), '3 days ago');
      expect(Ago.of(DateTime(2026, 10, 2), now: now), 'on 2 Oct 2026');
    });
  });
}
