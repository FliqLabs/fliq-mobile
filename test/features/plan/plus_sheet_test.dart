import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/plan/domain/entities/plan.dart';
import 'package:fliq/features/plan/domain/repositories/plan_repository.dart';
import 'package:fliq/features/plan/presentation/cubit/plan_cubit.dart';
import 'package:fliq/features/plan/presentation/cubit/plus_cubit.dart';
import 'package:fliq/features/plan/presentation/screens/plus_sheet.dart';
import 'package:fliq/features/plan/presentation/widgets/plus_marks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'plan_fixtures.dart';

/// A plan that answers from memory. Buying Plus turns the free plan into the Plus one, as the server does.
class FakePlans implements PlanRepository {
  FakePlans(this.current, {this.buyFailure});

  PlanOverview current;
  final Failure? buyFailure;
  final approvals = <String>[];

  @override
  Future<Result<PlanOverview>> plan() async => Ok(current);

  @override
  Future<Result<PlusPurchase>> buyPlus() async => buyFailure == null ? Ok(plusPurchase()) : Err(buyFailure!);

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof) async {
    approvals.add(sendId);
    current = plusPlan();
    return const Ok(DollarSendState.sending);
  }
}

final class _Signer implements SendSigner {
  @override
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) =>
      submit(const PasskeyProof('stamp'));
}

/// The aurora drifts forever, so the sheet never settles: a second of frames is enough for every rise and switch.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakePlans plans;
  late PlanCubit plan;
  late PlusCubit plus;
  var closed = 0;

  Future<void> host(WidgetTester tester, PlanOverview overview) async {
    plans = FakePlans(overview);
    plan = PlanCubit(plans);
    plus = PlusCubit(plans: plans, signer: _Signer(), onJoined: plan.load);
    await plan.load();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: plan),
          BlocProvider.value(value: plus),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: PlusSheet(onClose: () => closed++)),
        ),
      ),
    );
    await settle(tester);
  }

  tearDown(() async {
    await plus.close();
    await plan.close();
  });

  testWidgets(r'on the free plan it sells a first month at $9.99', (tester) async {
    await host(tester, freePlan());
    expect(find.text('fliq Plus'), findsOneWidget);
    expect(find.text('A month of sends on us, and double points.'), findsOneWidget);
    expect(find.text('50 covered sends'), findsOneWidget);
    expect(find.text('2× points'), findsOneWidget);
    expect(find.text('Renews only when you say'), findsOneWidget);
    expect(find.text('Free plan'), findsOneWidget);
    expect(find.text('3 of 5 free sends left'), findsOneWidget);
    expect(find.text(r'Get fliq Plus · $9.99'), findsOneWidget);
    expect(find.text(r'One $9.99 payment from your balance · no subscription'), findsOneWidget);
    expect(find.byType(PlusMark), findsOneWidget);
    expect(find.byType(PlusTag), findsNothing);
  });

  testWidgets('a member sees the month that is on and can add another', (tester) async {
    await host(tester, plusPlan());
    expect(find.text('Your month of sends on us is on.'), findsOneWidget);
    expect(find.text('Plus'), findsOneWidget);
    expect(find.text('47 of 50 covered sends left'), findsOneWidget);
    expect(find.text('Until Jan 22'), findsOneWidget);
    expect(find.text(r'Add another 30 days · $9.99'), findsOneWidget);
    expect(find.text(r'Get fliq Plus · $9.99'), findsNothing);
  });

  testWidgets('while the payment lands the sheet already says Plus', (tester) async {
    await host(tester, pendingPlan());
    expect(find.text('Plus'), findsOneWidget);
    expect(find.text('Starting as soon as your payment lands'), findsOneWidget);
    expect(find.text(r'Add another 30 days · $9.99'), findsOneWidget);
  });

  testWidgets('buying goes through the send confirm and ends on the welcome, not a dismissal', (tester) async {
    await host(tester, freePlan());
    await tester.tap(find.text(r'Get fliq Plus · $9.99'));
    await settle(tester);

    expect(find.text("You're sending fliq Plus"), findsOneWidget);
    expect(find.text('9.99'), findsOneWidget);
    expect(find.text('Covers'), findsOneWidget);
    expect(find.text('50 sends for 30 days'), findsOneWidget);
    expect(find.text('Fee'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('instant · no fee'), findsOneWidget);

    await tester.tap(find.text('Approve with passkey'));
    await settle(tester);

    expect(plans.approvals, ['sos_01m9kd2x4c8t7q6n5r3w2y1z0b']);
    expect(find.text("You're on"), findsOneWidget);
    expect(find.byType(PlusTag), findsOneWidget);
    expect(
      find.text('50 covered sends for the next 30 days, and 2× points on every friend who joins.'),
      findsOneWidget,
    );
    expect(plan.state.isOn, isTrue, reason: 'the plan is read again once the payment is approved');
    expect(closed, 0);

    await tester.tap(find.text('Done'));
    expect(closed, 1);
  });

  testWidgets('Not now goes back to the pitch with nothing paid', (tester) async {
    await host(tester, freePlan());
    await tester.tap(find.text(r'Get fliq Plus · $9.99'));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(find.text(r'Get fliq Plus · $9.99'), findsOneWidget);
    expect(plans.approvals, isEmpty);
  });

  testWidgets('a refused purchase says why on the pitch', (tester) async {
    plans = FakePlans(freePlan(), buyFailure: const ServerFailure('Not enough in your balance', status: 422));
    plan = PlanCubit(plans);
    plus = PlusCubit(plans: plans, signer: _Signer(), onJoined: plan.load);
    await plan.load();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: plan),
          BlocProvider.value(value: plus),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: PlusSheet(onClose: () {})),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text(r'Get fliq Plus · $9.99'));
    await settle(tester);
    expect(find.text('Not enough in your balance'), findsOneWidget);
    expect(find.text(r'Get fliq Plus · $9.99'), findsOneWidget);
  });
}
