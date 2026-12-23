import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance.dart';
import 'features/auth/presentation/bloc/session_cubit.dart';
import 'features/flight/presentation/cubit/flight_cubit.dart';
import 'features/flight/presentation/widgets/send_flight_view.dart';
import 'features/home/presentation/cubit/dollar_account_cubit.dart';
import 'features/home/presentation/widgets/dollar_account_gate.dart';
import 'features/lock/presentation/cubit/app_lock_cubit.dart';
import 'features/lock/presentation/widgets/app_lock_gate.dart';

class FliqApp extends StatefulWidget {
  const FliqApp({
    super.key,
    required this.session,
    required this.lock,
    required this.appearance,
    required this.flight,
    required this.dollarAccount,
  });

  final SessionCubit session;
  final AppLockCubit lock;
  final AppearanceCubit appearance;

  /// Money on the move, above every screen.
  final FlightCubit flight;

  /// Whether this account has its dollar account yet. Without one, a gate covers Home until it is set up.
  final DollarAccountCubit dollarAccount;

  @override
  State<FliqApp> createState() => _FliqAppState();
}

class _FliqAppState extends State<FliqApp> {
  late final GoRouter _router = buildRouter(widget.session);

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: widget.session),
      BlocProvider.value(value: widget.lock),
      BlocProvider.value(value: widget.appearance),
      BlocProvider.value(value: widget.flight),
      BlocProvider.value(value: widget.dollarAccount),
    ],
    child: BlocBuilder<AppearanceCubit, Appearance>(
      builder: (context, appearance) => MaterialApp.router(
        title: 'fliq',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: appearance.themeMode,
        // A new appearance applies at once, with no fade.
        themeAnimationDuration: Duration.zero,
        routerConfig: _router,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayFor(context.colors),
          // The lock covers everything. The dollar account gate sits under it, over the app, and the lock's own
          // set-up waits its turn while the gate is up.
          child: AppLockGate(
            holdsSetup: context.select<DollarAccountCubit, bool>((cubit) => cubit.state.needsSetUp),
            child: DollarAccountGate(child: FlightLayer(child: child ?? const SizedBox.shrink())),
          ),
        ),
      ),
    ),
  );
}
