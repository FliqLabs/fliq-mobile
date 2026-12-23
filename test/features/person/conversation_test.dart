import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/pay/domain/entities/pay_args.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:fliq/features/person/domain/entities/conversation.dart';
import 'package:fliq/features/person/domain/entities/person_payees.dart';
import 'package:flutter_test/flutter_test.dart';

ActivityItem _item(
  String id,
  ActivityKind kind,
  String handle, {
  String status = 'sent',
  String usd = '5.00',
  int day = 1,
}) => ActivityItem(
  id: id,
  kind: kind,
  status: status,
  at: DateTime.utc(2026, 12, day),
  partyName: 'Kemi Ade',
  nearAccount: '$handle.fliqaccount.near',
  usd: usd,
);

void main() {
  final newest = _item('c', ActivityKind.transferIn, 'kemi', status: 'received', usd: '2.00', day: 3);
  final failed = _item('b', ActivityKind.transferOut, 'kemi', status: 'failed', usd: '9.00', day: 2);
  final oldest = _item('a', ActivityKind.transferOut, 'kemi', usd: '7.50');
  final other = _item('d', ActivityKind.transferOut, 'tunde', day: 2);

  test('a person page lists only their payments, oldest first', () {
    final state = ActivityState(items: [newest, other, failed, oldest]);

    expect(state.withPerson('kemi'), [oldest, failed, newest]);
    expect(state.people.map((item) => item.handle), ['kemi', 'tunde']);
  });

  test('the chips are your last three different amounts, newest first, else 5, 10 and 20', () {
    final again = _item('e', ActivityKind.transferOut, 'kemi', usd: '7.50', day: 4);
    final more = _item('f', ActivityKind.transferOut, 'kemi', usd: '12.00', day: 5);
    final most = _item('g', ActivityKind.transferOut, 'kemi', usd: '20.00', day: 6);

    expect(Conversation.usualAmounts([oldest, failed, newest]), ['9.00', '7.50']);
    expect(Conversation.usualAmounts([oldest, failed, newest, again, more, most]), ['20.00', '12.00', '7.50']);
    expect(Conversation.suggestions([newest]), ['5', '10', '20']);
  });

  test('whole dollars drop the cents', () {
    expect(Conversation.dollars('5.00'), r'$5');
    expect(Conversation.dollars('7.5'), r'$7.50');
    expect(Conversation.dollars('1250'), r'$1,250');
  });

  test('bubbles say what happened', () {
    expect(Conversation.status(oldest), 'Sent');
    expect(Conversation.status(newest), 'Received');
    expect(Conversation.status(failed), "Didn't go through");
  });

  test('pay takes a payee alone or with an amount', () {
    final person = PersonPayees.from(oldest)!;

    expect(person, const PersonPayee(handle: 'kemi', displayName: 'Kemi Ade'));
    expect(PayArgs.from(person), PayArgs(person));
    expect(PayArgs.from(PayArgs(person, amount: '5')), PayArgs(person, amount: '5'));
    expect(PayArgs.from('nothing'), isNull);
  });
}
