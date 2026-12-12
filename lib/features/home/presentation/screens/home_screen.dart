import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../cubit/home_cubit.dart';
import '../widgets/balance_view.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Ground(
        child: SafeArea(
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) => RefreshIndicator(
              color: Colors.white,
              backgroundColor: AppColors.surface,
              onRefresh: context.read<HomeCubit>().refresh,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const _Header(),
                  const SizedBox(height: 56),
                  BalanceView(state: state, onToggleHidden: context.read<HomeCubit>().toggleHidden),
                  const SizedBox(height: 36),
                  PrimaryButton(
                    label: 'Send',
                    icon: Icons.send_rounded,
                    onPressed: () async {
                      final home = context.read<HomeCubit>();
                      await context.push(Routes.send);
                      await home.refresh();
                    },
                  ),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Text(
                        state.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppColors.warning),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _showAccount(context),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.surfaceRaised,
              foregroundImage: user?.photoUrl == null ? null : NetworkImage(user!.photoUrl!),
              child: const Icon(Icons.person, size: 18, color: AppColors.textSecondary),
            ),
          ),
          const Spacer(),
          Image.asset('assets/images/fliq_logo.png', height: 24),
          const Spacer(),
          const SizedBox(width: 36),
        ],
      ),
    );
  }

  void _showAccount(BuildContext context) {
    final session = context.read<SessionCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheet,
      builder: (_) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.logout, color: AppColors.danger),
          title: const Text('Sign out', style: TextStyle(color: AppColors.danger)),
          onTap: () {
            Navigator.of(context).pop();
            session.signOut();
          },
        ),
      ),
    );
  }
}
