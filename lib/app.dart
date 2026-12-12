import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/session_cubit.dart';

class FliqApp extends StatefulWidget {
  const FliqApp({super.key, required this.session});

  final SessionCubit session;

  @override
  State<FliqApp> createState() => _FliqAppState();
}

class _FliqAppState extends State<FliqApp> {
  late final GoRouter _router = buildRouter(widget.session);

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.session,
    child: MaterialApp.router(
      title: 'fliq',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: _router,
    ),
  );
}
