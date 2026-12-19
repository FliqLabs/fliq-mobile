import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../domain/entities/backup_status.dart';
import '../cubit/backup_cubit.dart';

/// Settings > Account backup. Says whether a new phone can get back into the account, and what to do if this one is
/// lost. The backup is the passkey: one saved in Google Password Manager follows the person to a new phone.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  static Future<void> open(BuildContext context) {
    final cubit = context.read<BackupCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: const BackupScreen()),
      ),
    );
  }

  static String title(BackupStatus? status, {required bool loaded}) => switch (status) {
    BackupStatus.backedUp => 'Your account is backed up',
    BackupStatus.notBackedUp => 'Not backed up yet',
    null => loaded ? "We couldn't check" : 'Checking',
  };

  static String detail(BackupStatus? status, {required bool loaded}) => switch (status) {
    BackupStatus.backedUp =>
      'If you lose this phone, sign in on a new one with the same Google account and your money is there.',
    BackupStatus.notBackedUp => 'Right now only this phone can move your money. If it is lost or reset, nobody can reach your balance, not even fliq.',
    null => loaded ? 'Check your connection and pull down to try again.' : ' ',
  };

  @override
  Widget build(BuildContext context) => FliqScreen(
    title: 'Account backup',
    body: BlocBuilder<BackupCubit, BackupState>(
      builder: (context, state) {
        final status = state.status;
        return RefreshIndicator(
          onRefresh: context.read<BackupCubit>().load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              StatusHeader(
                icon: status == BackupStatus.backedUp ? Icons.verified_user_outlined : Icons.shield_outlined,
                color: switch (status) {
                  BackupStatus.backedUp => AppColors.confirmed,
                  BackupStatus.notBackedUp => AppColors.warning,
                  null => AppColors.textSecondary,
                },
                title: title(status, loaded: state.loaded),
                detail: detail(status, loaded: state.loaded),
              ),
              const SectionLabel('How it works'),
              const FactGroup(
                facts: [
                  (Icons.key_outlined, 'Your passkey is saved in Google Password Manager, next to your passwords.'),
                  (
                    Icons.restore_rounded,
                    'On a new phone with the same Google account, open fliq and sign in with your passkey.',
                  ),
                  (
                    Icons.lock_outline_rounded,
                    'Keep your Google account safe. Someone who gets into your Google Password Manager could reach your money.',
                  ),
                ],
              ),
              const SectionLabel('If you lose this phone'),
              const FactGroup(
                facts: [
                  (Icons.smartphone_rounded, 'Sign in on your new phone with your passkey. Your balance is there.'),
                  (Icons.lock_reset_rounded, 'Your money stays put meanwhile. Nothing can leave without your passkey.'),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
