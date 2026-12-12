import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/session_cubit.dart';
import '../../features/auth/presentation/bloc/sign_in_cubit.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../di/injection.dart';
import 'routes.dart';
import 'session_listenable.dart';

GoRouter buildRouter(SessionCubit session) => GoRouter(
  initialLocation: Routes.loading,
  refreshListenable: BlocListenable(session),
  redirect: (context, state) {
    final at = state.matchedLocation;
    return switch (session.state) {
      SessionUnknown() => at == Routes.loading ? null : Routes.loading,
      SignedOut() => at == Routes.signIn ? null : Routes.signIn,
      SignedIn() => at == Routes.signIn || at == Routes.loading ? Routes.home : null,
    };
  },
  routes: [
    GoRoute(path: Routes.loading, builder: (_, _) => const Scaffold(backgroundColor: Colors.black)),
    GoRoute(
      path: Routes.signIn,
      builder: (_, _) => BlocProvider(create: (_) => getIt<SignInCubit>(), child: const SignInScreen()),
    ),
    GoRoute(
      path: Routes.home,
      builder: (_, _) => BlocProvider(create: (_) => getIt<HomeCubit>()..refresh(), child: const HomeScreen()),
    ),
  ],
);
