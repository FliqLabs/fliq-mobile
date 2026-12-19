import 'dart:typed_data';

import 'package:fliq/core/di/injection.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_line.dart';
import 'package:fliq/features/activity/domain/entities/receipt_document.dart';
import 'package:fliq/features/activity/domain/repositories/activity_repository.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_cubit.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_detail_cubit.dart';
import 'package:fliq/features/activity/presentation/screens/activity_screen.dart';
import 'package:fliq/features/activity/presentation/widgets/receipt_page.dart';
import 'package:fliq/features/activity/presentation/widgets/receipt_share.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/repositories/cash_out_repository.dart';
import 'package:fliq/features/home/presentation/widgets/recent_activity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Activity extends Mock implements ActivityRepository {}

class _CashOuts extends Mock implements CashOutRepository {}

final _now = DateTime.now();

ActivityItem _item(String id, ActivityKind kind, String status, {Duration ago = Duration.zero, String? party}) =>
    ActivityItem(
      id: id,
      refId: 'ref_$id',
      kind: kind,
      status: status,
      at: _now.subtract(ago),
      partyName: party ?? 'Kemi Ade',
      usd: '5.00',
      localAmount: kind == ActivityKind.payout ? '7600.00' : null,
      localCurrency: kind == ActivityKind.payout ? 'NGN' : null,
      provider: kind == ActivityKind.payout ? 'paycrest' : null,
    );

Future<ActivityCubit> _cubit(List<ActivityItem> items) async {
  final activity = _Activity();
  when(() => activity.last).thenReturn(null);
  when(() => activity.remembered()).thenAnswer((_) async => null);
  when(() => activity.page()).thenAnswer((_) async => Ok(ActivityPage(items: items)));
  final cubit = ActivityCubit(activity, pollEvery: const Duration(days: 1));
  await cubit.refresh();
  return cubit;
}

Widget _app(ActivityCubit cubit, Widget child) => BlocProvider.value(
  value: cubit,
  child: MaterialApp(theme: AppTheme.dark, home: child),
);

void main() {
  setUpAll(() {
    final cashOuts = _CashOuts();
    when(() => cashOuts.cashOut(any())).thenAnswer(
      (_) async => const Ok(CashOut(id: 'ref_p', stage: CashOutStage.settled, reference: '000013261219')),
    );
    getIt.registerFactory(() => ActivityDetailCubit(cashOuts));
  });

  testWidgets('Activity groups rows by day', (tester) async {
    final cubit = await _cubit([
      _item('t', ActivityKind.transferIn, 'received'),
      _item('p', ActivityKind.payout, 'paid', ago: const Duration(days: 1), party: 'TUNDE BELLO'),
    ]);
    await tester.pumpWidget(_app(cubit, const ActivityScreen()));
    await tester.pump();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Kemi Ade'), findsOneWidget);
    expect(find.text('₦7,600'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
  });

  testWidgets('Activity with nothing yet says so, as the iPhone does', (tester) async {
    final cubit = await _cubit([]);
    await tester.pumpWidget(_app(cubit, const ActivityScreen()));
    await tester.pump();

    expect(find.text('Nothing yet'), findsOneWidget);
    expect(find.text('Your first receipt lands here.'), findsOneWidget);
  });

  testWidgets('tapping a row opens its detail with the timeline, the facts and the bank reference', (tester) async {
    final cubit = await _cubit([_item('p', ActivityKind.payout, 'paid', party: 'TUNDE BELLO')]);
    await tester.pumpWidget(_app(cubit, const ActivityScreen()));
    await tester.pump();

    await tester.tap(find.text('TUNDE BELLO'));
    await tester.pumpAndSettle();

    expect(find.text('Cash out completed'), findsOneWidget);
    expect(find.text('Left your balance'), findsOneWidget);
    expect(find.text('Paid out by'), findsOneWidget);
    expect(find.text('Paycrest'), findsWidgets);
    expect(find.text('NIP session ID'), findsOneWidget);
    expect(find.text('000013261219'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Share receipt'), findsOneWidget);

    await tester.ensureVisible(find.text('Share receipt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Share as image'), findsOneWidget);
    expect(find.text('Share as text'), findsOneWidget);
  });

  testWidgets('Home shows what finished in Recent, and money on its way in its own card', (tester) async {
    final cubit = await _cubit([
      _item('m', ActivityKind.payout, 'pending', ago: const Duration(seconds: 9), party: 'DARA OKONKWO'),
      _item('t', ActivityKind.transferIn, 'received'),
    ]);
    await tester.pumpWidget(_app(cubit, const Scaffold(body: SingleChildScrollView(child: RecentActivity()))));
    await tester.pump();

    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Kemi Ade'), findsOneWidget);
    expect(find.text('₦7,600 to DARA OKONKWO'), findsOneWidget);
    expect(find.textContaining('With Paycrest · 0:'), findsOneWidget);

    await tester.tap(find.text('Kemi Ade'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Transfer completed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await cubit.close();
  });

  testWidgets('Home before anything moved', (tester) async {
    final cubit = await _cubit([]);
    await tester.pumpWidget(_app(cubit, const Scaffold(body: RecentActivity())));
    await tester.pump();

    expect(find.text('No transactions yet'), findsOneWidget);
    expect(find.text('Add or send money and it shows up here.'), findsOneWidget);
  });

  testWidgets('the receipt draws as an image to share', (tester) async {
    final line = ActivityLine.of(_item('p', ActivityKind.payout, 'paid'), bankReference: '000013261219');
    final document = ReceiptDocument.of(line);
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (built) {
            context = built;
            return const SizedBox();
          },
        ),
      ),
    );

    late Future<Uint8List?> pending;
    await tester.runAsync(() async {
      pending = ReceiptShare.image(context, document, pixelRatio: 1);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    final bytes = await tester.runAsync(() => pending);
    await tester.pump();

    expect(bytes, isNotNull);
    expect(bytes!.sublist(1, 4), 'PNG'.codeUnits);
    expect(find.byType(ReceiptPage), findsNothing);
  });

  testWidgets('the receipt page shows the bank proof', (tester) async {
    final line = ActivityLine.of(_item('p', ActivityKind.payout, 'paid'), bankReference: '000013261219');
    tester.view.physicalSize = const Size(700, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          child: ReceiptPage(document: ReceiptDocument.of(line), issued: DateTime.utc(2026, 12, 19)),
        ),
      ),
    );

    expect(find.text('Proof of payment'), findsOneWidget);
    expect(find.text('Check it with the bank'), findsOneWidget);
    expect(find.text('000013261219'), findsOneWidget);
    expect(find.text('CASH OUT'), findsOneWidget);
  });
}
