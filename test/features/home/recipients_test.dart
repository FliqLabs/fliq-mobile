import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/home/domain/entities/recent_recipient.dart';
import 'package:fliq/features/home/presentation/cubit/recipients_cubit.dart';
import 'package:fliq/features/home/presentation/widgets/recipients_view.dart';
import 'package:fliq/features/home/presentation/widgets/swipe_to_recipients.dart';
import 'package:fliq/features/send/domain/entities/fliq_person.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:fliq/features/send/domain/entities/verified_account.dart';
import 'package:fliq/features/send/domain/repositories/people_repository.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _own = SavedBank(
  recipientId: 'r1',
  accountName: 'SAMPLE USER',
  bankCode: '999992',
  bankName: 'OPay',
  last4: '0001',
  isOwn: true,
);
const _tunde = SavedBank(
  recipientId: 'r2',
  accountName: 'TUNDE BELLO',
  bankCode: '058',
  bankName: 'GTBank',
  last4: '1234',
);
const _ada = FliqPerson(handle: 'ada', displayName: 'Ada Lovelace');
const _kemi = FliqPerson(handle: 'kemi.fliqaccount.near');

ActivityItem _paid(ActivityKind kind, int day, {String? institution, String? last4, String? account}) => ActivityItem(
  id: '$kind$day',
  kind: kind,
  status: 'paid',
  at: DateTime(2026, 12, day),
  partyName: 'x',
  institution: institution,
  last4: last4,
  nearAccount: account,
);

class _Activity implements ActivityRepository {
  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) async =>
      const Ok(ActivityPage(items: <ActivityItem>[]));
  @override
  ActivityPage? get last => null;
  @override
  Future<ActivityPage?> remembered() async => null;
  @override
  Future<void> forget() async {}
}

class _Recipients implements RecipientsRepository {
  _Recipients(this.banks);

  final List<SavedBank> banks;

  @override
  Future<Result<List<SavedBank>>> savedBanks() async => Ok(banks);
  @override
  Future<Result<List<Institution>>> institutions() async => const Ok([]);
  @override
  Future<Result<VerifiedAccount>> verify({required String bankCode, required String number}) async =>
      const Err(OfflineFailure());
  @override
  Future<Result<SavedBank>> save(VerifiedAccount account) async => const Err(OfflineFailure());
  @override
  Future<Result<void>> markOwn(String recipientId, {required bool own}) async => const Ok(null);
  @override
  Future<Result<void>> remove(String recipientId) async => const Ok(null);
}

class _People implements PeopleRepository {
  _People(this.people);

  final List<FliqPerson> people;

  @override
  Future<Result<List<FliqPerson>>> recent() async => Ok(people);
  @override
  Future<Result<List<FliqPerson>>> find(String query) => recent();
  @override
  Future<Result<FliqPerson>> lookup(String handle) async => const Err(OfflineFailure());
}

void main() {
  group('RecentRecipients', () {
    test('paid ones come first, newest first; the rest keep their order after them', () {
      final merged = RecentRecipients.merge(
        banks: const [_tunde, _own],
        people: const [_ada, _kemi],
        history: [
          _paid(ActivityKind.payout, 3, institution: '058', last4: '1234'),
          _paid(ActivityKind.transferOut, 5, account: 'kemi.fliqaccount.near'),
        ],
      );
      expect(merged.map((recipient) => recipient.name), ['@kemi', 'Tunde Bello', 'Sample User', 'Ada Lovelace']);
    });

    test('a bank reads as "Tunde Bello" and "GTBank 1234", a person by their fliq name, never the account', () {
      const bank = BankRecipient(_tunde);
      expect((bank.name, bank.firstName, bank.detail), ('Tunde Bello', 'Tunde', 'GTBank 1234'));
      const person = PersonRecipient(_kemi);
      expect((person.name, person.detail), ('@kemi', '@kemi'));
      expect(person.accessibilityLabel, 'Pay @kemi, @kemi');
      expect(person.detail, isNot(contains('near')));
    });

    test('the same bank account saved twice shows once', () {
      final merged = RecentRecipients.merge(banks: const [_tunde, _tunde], people: const [], history: const []);
      expect(merged, hasLength(1));
    });

    test('filters by kind and searches names, banks and fliq names', () {
      final all = RecentRecipients.merge(banks: const [_tunde, _own], people: const [_ada], history: const []);
      expect(RecentRecipients.filter(all, RecipientFilter.banks, ''), hasLength(2));
      expect(RecentRecipients.filter(all, RecipientFilter.stablecoins, ''), isEmpty);
      expect(RecentRecipients.filter(all, RecipientFilter.all, 'gtb').single.name, 'Tunde Bello');
      expect(RecentRecipients.filter(all, RecipientFilter.all, '@ada').single.name, 'Ada Lovelace');
      expect(RecipientFilter.values.map((filter) => filter.title), ['All', 'Banks', 'Stablecoins']);
      expect(RecipientFilter.values.map((filter) => filter.emptyText), [
        'No one yet',
        'No bank accounts yet',
        'No saved wallets yet',
      ]);
    });
  });

  group('SwipeReveal', () {
    test('follows the finger and stays between closed and open', () {
      expect(SwipeReveal.track(startedOpen: false, dx: 100, width: 400), 0.25);
      expect(SwipeReveal.track(startedOpen: false, dx: -50, width: 400), 0);
      expect(SwipeReveal.track(startedOpen: true, dx: -100, width: 400), 0.75);
    });

    test('settles open past a third of the way, or on a flick', () {
      expect(SwipeReveal.settlesOpen(startedOpen: false, progress: 0.34, velocity: 0), isFalse);
      expect(SwipeReveal.settlesOpen(startedOpen: false, progress: 0.35, velocity: 0), isTrue);
      expect(SwipeReveal.settlesOpen(startedOpen: false, progress: 0.05, velocity: 600), isTrue);
      expect(SwipeReveal.settlesOpen(startedOpen: true, progress: 0.7, velocity: 0), isTrue);
      expect(SwipeReveal.settlesOpen(startedOpen: true, progress: 0.6, velocity: 0), isFalse);
      expect(SwipeReveal.settlesOpen(startedOpen: true, progress: 0.9, velocity: -600), isFalse);
    });
  });

  group('on screen', () {
    Future<(ValueNotifier<bool>, List<String>)> show(
      WidgetTester tester, {
      List<SavedBank> banks = const [_tunde],
      List<FliqPerson> people = const [_ada],
    }) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final open = ValueNotifier(false);
      final opened = <String>[];
      final activity = ActivityCubit(_Activity());
      final saved = RecipientsCubit(recipients: _Recipients(banks), people: _People(people));
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: activity),
            BlocProvider.value(value: saved),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: SwipeToRecipients(
                isOpen: open,
                home: const ColoredBox(
                  color: Colors.black,
                  child: Center(child: Text('Home')),
                ),
                recipients: (isShown) => RecipientsView(
                  isShown: isShown,
                  onBack: () => open.value = false,
                  onAdd: () => opened.add('add'),
                  onSend: () => opened.add('send'),
                  onPay: (recipient) => opened.add(recipient.id),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (open, opened);
    }

    testWidgets('a swipe toward the right edge pulls Recipients in, and paying opens the recipient', (tester) async {
      final (open, opened) = await show(tester);
      expect(find.text('Recipients'), findsNothing);

      await tester.drag(find.text('Home'), const Offset(250, 0));
      await tester.pumpAndSettle();
      expect(open.value, isTrue);
      expect(find.text('Recipients'), findsOneWidget);
      expect(find.text('Tunde'), findsOneWidget);
      expect(find.text('GTBank 1234'), findsOneWidget);
      expect(find.text('Ada Lovelace'), findsOneWidget);

      await tester.tap(find.text('Tunde'));
      await tester.pump();
      expect(opened, ['bank-r2']);

      await tester.tap(find.bySemanticsLabel('Add a bank account'));
      await tester.pump();
      expect(opened.last, 'add');
    });

    testWidgets('a short swipe springs back to Home, and swiping back closes Recipients', (tester) async {
      final (open, _) = await show(tester);
      await tester.timedDrag(find.text('Home'), const Offset(60, 0), const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(open.value, isFalse);

      open.value = true;
      await tester.pumpAndSettle();
      await tester.drag(find.text('Recipients'), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(open.value, isFalse);
    });

    testWidgets('Android back closes Recipients instead of leaving Home', (tester) async {
      final (open, _) = await show(tester);
      open.value = true;
      await tester.pumpAndSettle();
      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handled, isTrue);
      expect(open.value, isFalse);
    });

    testWidgets('with no one yet it says so and offers Send', (tester) async {
      final (open, opened) = await show(tester, banks: const [], people: const []);
      open.value = true;
      await tester.pumpAndSettle();
      expect(find.text('People you pay show up here'), findsOneWidget);
      await tester.tap(find.text('Send'));
      await tester.pump();
      expect(opened, ['send']);
    });

    testWidgets('filters and searches the list', (tester) async {
      final (open, _) = await show(tester, banks: const [_tunde, _own]);
      open.value = true;
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stablecoins'));
      await tester.pumpAndSettle();
      expect(find.text('No saved wallets yet'), findsOneWidget);
      await tester.tap(find.text('All'));
      await tester.tap(find.bySemanticsLabel('Search recipients'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No one matches “zzz”'), findsOneWidget);
    });
  });
}
