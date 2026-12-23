import 'dart:io';
import 'dart:ui' as ui;

import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/coins/coin.dart';
import 'package:fliq/core/widgets/wordmark.dart';
import 'package:fliq/features/home/presentation/widgets/home_cards.dart';
import 'package:fliq/features/pay/domain/entities/dollar_send.dart';
import 'package:fliq/features/plan/domain/entities/plan.dart';
import 'package:fliq/features/plan/domain/repositories/plan_repository.dart';
import 'package:fliq/features/plan/presentation/cubit/plan_cubit.dart';
import 'package:fliq/features/plan/presentation/cubit/plus_cubit.dart';
import 'package:fliq/features/plan/presentation/screens/plus_sheet.dart';
import 'package:fliq/features/plan/presentation/widgets/plus_marks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/features/plan/plan_fixtures.dart';

/// Pictures of the Plus sheet in each state, the Home card and the tag, for the PR. Run with
/// `flutter test test_screens/plus_shots_test.dart`; they land in SHOTS_DIR.
final _out = Platform.environment['SHOTS_DIR'] ?? '/private/tmp/claude-501/s/256165601475/scratchpad/plus-shots';
final _fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
final _light = Platform.environment['SHOTS_THEME'] == 'light';

class _Plans implements PlanRepository {
  _Plans(this.current);

  PlanOverview current;

  @override
  Future<Result<PlanOverview>> plan() async => Ok(current);

  @override
  Future<Result<PlusPurchase>> buyPlus() async => Ok(plusPurchase());

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof) async {
    current = plusPlan();
    return const Ok(DollarSendState.sending);
  }
}

final class _Signer implements SendSigner {
  @override
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) =>
      submit(const PasskeyProof('stamp'));
}

Future<void> _loadFonts() async {
  final inter = FontLoader('Inter');
  for (final weight in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(File('assets/fonts/Inter-$weight.ttf').readAsBytes().then(ByteData.sublistView));
  }
  await inter.load();
  for (final family in ['Roboto', 'FlutterTest']) {
    final roboto = FontLoader(family);
    for (final weight in ['Light', 'Regular', 'Medium', 'Bold']) {
      roboto.addFont(File('$_fonts/Roboto-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await roboto.load();
  }
}

Future<void> _frames(WidgetTester tester, Duration total) async {
  for (var elapsed = Duration.zero; elapsed < total; elapsed += const Duration(milliseconds: 16)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget screen, {
  List<BlocProvider> providers = const [],
  Future<void> Function()? act,
}) async {
  final boundary = GlobalKey();
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _light ? AppTheme.light : AppTheme.dark,
        home: providers.isEmpty ? screen : MultiBlocProvider(providers: providers, child: screen),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await _frames(tester, const Duration(milliseconds: 1200));
  if (act != null) {
    await act();
    await _frames(tester, const Duration(milliseconds: 1200));
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await _frames(tester, const Duration(milliseconds: 400));
  }
  await tester.runAsync(() async {
    final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadFonts);

  Future<void> sheet(WidgetTester tester, String name, PlanOverview overview, {Future<void> Function()? act}) async {
    final plans = _Plans(overview);
    final plan = PlanCubit(plans);
    final plus = PlusCubit(plans: plans, signer: _Signer(), onJoined: plan.load);
    await plan.load();
    await _shot(
      tester,
      name,
      Scaffold(body: PlusSheet(onClose: () {})),
      providers: [
        BlocProvider<PlanCubit>.value(value: plan),
        BlocProvider<PlusCubit>.value(value: plus),
      ],
      act: act,
    );
  }

  testWidgets('plus-free', (tester) => sheet(tester, 'plus-free', freePlan()));
  testWidgets('plus-member', (tester) => sheet(tester, 'plus-member', plusPlan()));
  testWidgets(
    'plus-confirm',
    (tester) => sheet(tester, 'plus-confirm', freePlan(), act: () => tester.tap(find.text(r'Get fliq Plus · $9.99'))),
  );
  testWidgets(
    'plus-welcome',
    (tester) => sheet(
      tester,
      'plus-welcome',
      freePlan(),
      act: () async {
        await tester.tap(find.text(r'Get fliq Plus · $9.99'));
        await _frames(tester, const Duration(milliseconds: 600));
        await tester.tap(find.text('Approve with passkey'));
      },
    ),
  );

  testWidgets('home-plus-card', (tester) async {
    await tester.runAsync(CoinImages.ensure);
    await _shot(
      tester,
      'home-plus-card',
      Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [Wordmark(), SizedBox(width: 6), PlusTag()],
              ),
              const SizedBox(height: 40),
              HomeCards(
                history: const [],
                hidesBalance: false,
                onSend: () {},
                onGetPaid: () {},
                plan: freePlan(),
                onPlus: () {},
              ),
            ],
          ),
        ),
      ),
      act: () => tester.drag(find.byType(PageView), const Offset(-400, 0)),
    );
  });
}
