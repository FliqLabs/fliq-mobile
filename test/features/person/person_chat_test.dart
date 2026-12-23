import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/pay/domain/entities/payee.dart';
import 'package:fliq/features/pay/domain/repositories/dollar_send_repository.dart';
import 'package:fliq/features/pay/presentation/cubit/pay_cubit.dart';
import 'package:fliq/features/person/presentation/screens/person_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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
  const person = PersonPayee(handle: 'kemi', displayName: 'Kemi Ade');
  const approval = Approval(body: '{}', rpId: 'fliq.cash', credentialIds: ['cred']);
  const draft = DollarSendDraft(
    sendId: 'sos_1',
    toName: 'Kemi Ade',
    usd: '10.00',
    feeUsd: '0.00',
    receiveAmount: '10.00',
    receiveCurrency: 'USD',
    approval: approval,
  );

  late _Sends sends;
  late _Stamper stamper;
  late PayCubit pay;
  late ActivityCubit activity;

  setUpAll(() => registerFallbackValue(person));

  setUp(() {
    sends = _Sends();
    stamper = _Stamper();
    final balances = _Balances();
    when(balances.balance).thenAnswer((_) async => const Ok(DollarBalance(usd: '248.50', onTheWayUsd: '0.00')));
    pay = PayCubit(payee: person, sends: sends, balances: balances, signer: PasskeySendSigner(stamper));
    activity = ActivityCubit(_Activity());
  });

  tearDown(() async {
    await pay.close();
    await activity.close();
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pay.loadBalance();
    await activity.refresh();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<PayCubit>.value(value: pay),
          BlocProvider<ActivityCubit>.value(value: activity),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const PersonScreen(person: person),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows @handle, the balance and the usual amounts, never an account string', (tester) async {
    await show(tester);

    expect(find.text('@kemi'), findsOneWidget);
    expect(find.text(r'You have $248.50'), findsOneWidget);
    expect(find.text(r'$5'), findsOneWidget);
    expect(find.text(r'$10'), findsOneWidget);
    expect(find.text(r'$20'), findsOneWidget);
    expect(find.textContaining('.near'), findsNothing);
  });

  testWidgets('a chip fills the amount and the arrow sends from the chat', (tester) async {
    when(() => sends.draft(person, '10.00')).thenAnswer((_) async => const Ok(draft));
    when(() => stamper.stamp(approval)).thenAnswer((_) async => 'stamp');
    when(() => sends.approve('sos_1', const PasskeyProof('stamp')))
        .thenAnswer((_) async => const Ok(DollarSendState.sending));
    await show(tester);

    await tester.tap(find.text(r'$10'));
    await tester.pump();
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);
    verifyNever(() => sends.draft(any(), any()));

    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pumpAndSettle();

    verify(() => sends.draft(person, '10.00')).called(1);
    expect(pay.state.amount, isEmpty);
  });
}
