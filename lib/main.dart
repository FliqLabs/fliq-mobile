import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/theme/appearance.dart';
import 'features/auth/presentation/bloc/session_cubit.dart';
import 'features/flight/presentation/cubit/flight_cubit.dart';
import 'features/home/presentation/cubit/dollar_account_cubit.dart';
import 'features/lock/presentation/cubit/app_lock_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  final session = getIt<SessionCubit>();
  unawaited(session.start());
  // Read while the splash is still up, so fliq opens already locked and balances never flash.
  final lock = getIt<AppLockCubit>();
  final appearance = getIt<AppearanceCubit>();
  await Future.wait([lock.load(), appearance.load()]);
  runApp(
    FliqApp(
      session: session,
      lock: lock,
      appearance: appearance,
      flight: getIt<FlightCubit>(),
      dollarAccount: getIt<DollarAccountCubit>(),
    ),
  );
}
