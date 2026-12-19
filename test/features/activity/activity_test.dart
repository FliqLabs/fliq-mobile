import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/features/activity/data/datasources/activity_cache.dart';
import 'package:fliq/features/activity/data/datasources/activity_remote_data_source.dart';
import 'package:fliq/features/activity/data/models/activity_model.dart';
import 'package:fliq/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

class _Activity extends Mock implements ActivityRepository {}

/// The real data source over a fake server that answers one page, with the cursor it was asked for.
ActivityRemoteDataSource _remote(List<Uri> asked) => ActivityRemoteDataSource(
  ApiClient(
    http: MockClient((request) async {
      asked.add(request.url);
      return http.Response(
        jsonEncode({
          'items': [_transfer],
          'next_cursor': request.url.queryParameters['cursor'] == null ? 'c2' : null,
        }),
        200,
      );
    }),
    sessions: MemorySessionStore(
      SessionTokens(accessToken: 'a', refreshToken: 'r', expiresAt: DateTime.now().add(const Duration(hours: 1))),
    ),
    baseUrl: 'https://api.test',
  ),
);

final Json _transfer = {
  'activity_id': 'act_1',
  'kind': 'transfer_in',
  'status': 'received',
  'at': '2026-12-01T10:00:00.000Z',
  'party': {
    'name': 'Kemi Ade',
    'near_account': 'kemi.fliqaccount.near',
    'institution': null,
    'account_last4': null,
    'photo_url': null,
  },
  'usd': '5.00',
  'ref_id': 'tr_1',
};

class _Recipients extends Mock implements RecipientsRepository {}

ActivityItem _item(
  String id,
  ActivityKind kind, {
  String status = 'sent',
  String? near,
  String usd = '5.00',
  DateTime? at,
}) => ActivityItem(
  id: id,
  kind: kind,
  status: status,
  at: at ?? DateTime.utc(2026, 12, 1),
  partyName: 'Kemi Ade',
  nearAccount: near,
  usd: usd,
);

final Json _payout = {
  'activity_id': 'act_coo_1',
  'kind': 'payout',
  'status': 'paid',
  'at': '2026-12-01T10:00:00.000Z',
  'party': {
    'name': 'TUNDE BELLO',
    'near_account': null,
    'institution': '058',
    'account_last4': '1234',
    'photo_url': null,
  },
  'provider': 'paycrest',
  'agent': null,
  'local': {'amount': '68816.00', 'currency': 'NGN'},
  'usd': '45.00',
  'token': null,
  'seconds': 12,
  'reason': null,
  'ref_id': 'coo_1',
  'tx_hash': null,
};

void main() {
  test('reads a page from the server', () {
    final page = ActivityModel.page({
      'items': [
        {
          'activity_id': 'act_1',
          'kind': 'transfer_in',
          'status': 'received',
          'at': '2026-12-01T10:00:00Z',
          'party': {
            'name': 'Kemi Ade',
            'near_account': 'kemi.fliqaccount.near',
            'institution': null,
            'account_last4': null,
            'photo_url': null,
          },
          'usd': '5.00',
        },
        _payout,
      ],
      'next_cursor': 'c2',
    });

    expect(page.nextCursor, 'c2');
    expect(page.items.first.kind, ActivityKind.transferIn);
    expect(page.items.first.handle, 'kemi');
    expect(page.items.first.isWithPerson, isTrue);
    expect(page.items.first.refId, 'act_1');
    final payout = page.items.last;
    expect(payout.nairaAmount, 68816);
    expect(payout.provider, 'paycrest');
    expect(payout.seconds, 12);
    expect(payout.refId, 'coo_1');
    expect(payout.localAmount, '68816.00');
  });

  test('a kind fliq does not know yet reads as unknown, not refused', () {
    expect(ActivityKind.read('earn'), ActivityKind.unknown);
    expect(ActivityKind.read('refused'), ActivityKind.refused);
  });

  test('a row written to the phone reads back the same', () {
    final item = ActivityModel.item(_payout);
    expect(ActivityModel.item(ActivityModel.toJson(item)), item);
  });

  group('ActivityRepositoryImpl', () {
    late List<Uri> asked;
    late MemoryActivityCache cache;
    final first = ActivityModel.item(_transfer);

    setUp(() {
      asked = [];
      cache = MemoryActivityCache();
    });

    test('reads my activity a page at a time', () async {
      final repository = ActivityRepositoryImpl(_remote(asked), cache);

      final page = await repository.page();
      await repository.page(cursor: 'c2');

      expect((page as Ok<ActivityPage>).value.nextCursor, 'c2');
      expect(asked.first.path, '/activity');
      expect(asked.first.queryParameters, {'filter': 'mine', 'limit': '25'});
      expect(asked.last.queryParameters['cursor'], 'c2');
    });

    test('keeps the first page for the next screen and the next launch', () async {
      final repository = ActivityRepositoryImpl(_remote(asked), cache);

      expect(repository.last, isNull);
      await repository.page();
      await Future<void>.delayed(Duration.zero);

      expect(repository.last?.items, [first]);
      expect(await cache.read(), [first]);
    });

    test('a later page is not kept as the first', () async {
      final repository = ActivityRepositoryImpl(_remote(asked), cache);

      await repository.page(cursor: 'c2');

      expect(repository.last, isNull);
      expect(await cache.read(), isNull);
    });

    test('remembers what the last launch read, and forgets it on sign out', () async {
      await cache.save([first]);
      final repository = ActivityRepositoryImpl(_remote(asked), cache);

      expect((await repository.remembered())?.items, [first]);
      await repository.forget();
      expect(await repository.remembered(), isNull);
    });
  });

  group('ActivityCubit', () {
    late _Activity activity;
    final first = _item('a', ActivityKind.transferOut, near: 'kemi.fliqaccount.near');
    final second = _item('b', ActivityKind.payout);

    setUp(() {
      activity = _Activity();
      when(() => activity.last).thenReturn(null);
      when(() => activity.remembered()).thenAnswer((_) async => null);
    });

    blocTest<ActivityCubit, ActivityState>(
      'loads the first page, then the next',
      setUp: () {
        when(() => activity.page()).thenAnswer((_) async => Ok(ActivityPage(items: [first], nextCursor: 'c2')));
        when(() => activity.page(cursor: 'c2')).thenAnswer((_) async => Ok(ActivityPage(items: [second])));
      },
      build: () => ActivityCubit(activity),
      act: (cubit) async {
        await cubit.refresh();
        await cubit.loadMore();
      },
      verify: (cubit) {
        expect(cubit.state.items, [first, second]);
        expect(cubit.state.hasMore, isFalse);
        expect(cubit.state.withPerson('kemi'), [first]);
      },
    );

    blocTest<ActivityCubit, ActivityState>(
      'shows the error',
      setUp: () =>
          when(() => activity.page()).thenAnswer((_) async => const Err(ServerFailure('Try again', status: 500))),
      build: () => ActivityCubit(activity),
      act: (cubit) => cubit.refresh(),
      verify: (cubit) {
        expect(cubit.state.error, 'Try again');
        expect(cubit.state.hasLoaded, isTrue);
      },
    );

    test('opens on the history already read in this session, with no wait', () {
      when(() => activity.last).thenReturn(ActivityPage(items: [first]));
      final cubit = ActivityCubit(activity);

      expect(cubit.state.items, [first]);
      expect(cubit.state.hasLoaded, isTrue);
    });

    blocTest<ActivityCubit, ActivityState>(
      'shows the history kept from last time before the live one arrives',
      setUp: () {
        when(() => activity.remembered()).thenAnswer((_) async => ActivityPage(items: [second]));
        when(() => activity.page()).thenAnswer((_) async => Ok(ActivityPage(items: [first, second])));
      },
      build: () => ActivityCubit(activity),
      act: (cubit) => cubit.refresh(),
      expect: () => [
        ActivityState(items: [second], hasLoaded: true),
        ActivityState(items: [second], hasLoaded: true, isLoading: true),
        ActivityState(items: [first, second], hasLoaded: true),
      ],
    );

    blocTest<ActivityCubit, ActivityState>(
      'reads again while something is on its way, and stops once it lands',
      setUp: () {
        final pending = _item('p', ActivityKind.payout, status: 'pending', at: DateTime.now());
        var calls = 0;
        when(() => activity.page()).thenAnswer((_) async {
          calls += 1;
          return Ok(ActivityPage(items: [if (calls == 1) pending else pending.withStatus('paid')]));
        });
      },
      build: () => ActivityCubit(activity, pollEvery: const Duration(milliseconds: 10)),
      act: (cubit) => cubit.refresh(),
      wait: const Duration(milliseconds: 80),
      verify: (cubit) {
        verify(() => activity.page()).called(2);
        expect(cubit.state.items.single.status, 'paid');
      },
    );

    blocTest<ActivityCubit, ActivityState>(
      'loads bank names beside the history',
      setUp: () {
        when(() => activity.page()).thenAnswer((_) async => Ok(ActivityPage(items: [second])));
      },
      build: () {
        final recipients = _Recipients();
        when(recipients.institutions).thenAnswer(
          (_) async => const Ok([Institution(code: '058', name: 'GTBank', logoKey: 'gtbank')]),
        );
        return ActivityCubit(activity, recipients: recipients);
      },
      act: (cubit) => cubit.refresh(),
      verify: (cubit) => expect(cubit.state.institutions['058']?.name, 'GTBank'),
    );

    test('Recent shows what finished, and money on its way gets its own card', () {
      final moving = _item('m', ActivityKind.transferOut, status: 'pending');
      final done = [for (var i = 0; i < 6; i++) _item('d$i', ActivityKind.transferIn, status: 'received')];
      final state = ActivityState(items: [moving, ...done], hasLoaded: true);

      expect(state.recent.map((line) => line.id), ['d0', 'd1', 'd2', 'd3']);
      expect(state.moving.single.id, 'm');
    });
  });
}
