import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/session_cubit.dart';
import 'features/lock/presentation/cubit/app_lock_cubit.dart';
import 'features/lock/presentation/widgets/app_lock_gate.dart';

class FliqApp extends StatefulWidget {
  const FliqApp({super.key, required this.session, required this.lock});

  final SessionCubit session;
  final AppLockCubit lock;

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
    ],
    child: MaterialApp.router(
      title: 'fliq',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: _router,
      builder: (_, child) => AppLockGate(child: child ?? const SizedBox.shrink()),
    ),
  );
}
