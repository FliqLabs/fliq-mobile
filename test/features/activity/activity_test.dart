import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/activity/data/models/activity_model.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_words.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Activity extends Mock implements ActivityRepository {}

ActivityItem _item(String id, ActivityKind kind, {String status = 'sent', String? near, String usd = '5.00'}) =>
    ActivityItem(
      id: id,
      kind: kind,
      status: status,
      at: DateTime.utc(2026, 12, 1),
      partyName: 'Kemi Ade',
      nearAccount: near,
      usd: usd,
    );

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
      ],
      'next_cursor': 'c2',
    });

    expect(page.nextCursor, 'c2');
    expect(page.items.single.kind, ActivityKind.transferIn);
    expect(page.items.single.handle, 'kemi');
    expect(page.items.single.isWithPerson, isTrue);
  });

  test('words are plain and in dollars', () {
    final received = _item('a', ActivityKind.transferIn, status: 'received', near: 'kemi.fliqaccount.near');
    final failed = _item('b', ActivityKind.payout, status: 'failed');
    final added = _item('c', ActivityKind.deposit, status: 'received');

    expect(ActivityWords.title(received), 'From Kemi Ade');
    expect(ActivityWords.amount(received), '+\$5.00');
    expect(ActivityWords.status(failed.status), "Didn't go through");
    expect(ActivityWords.amount(failed), '\$5.00');
    expect(ActivityWords.title(added), 'Added money');
    expect(ActivityWords.showsCrypto('usdc wallet'), isTrue);
  });

  group('ActivityCubit', () {
    late _Activity activity;
    final first = _item('a', ActivityKind.transferOut, near: 'kemi.fliqaccount.near');
    final second = _item('b', ActivityKind.payout);

    setUp(() => activity = _Activity());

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
      verify: (cubit) => expect(cubit.state.error, 'Try again'),
    );
  });
}
