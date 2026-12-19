import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/grouped.dart';
import '../../domain/entities/backup_status.dart';
import '../cubit/backup_cubit.dart';
import '../screens/backup_screen.dart';
import '../screens/passkeys_screen.dart';

/// Settings' "Security" group: the passkeys on the account and whether a new phone can get back in.
class SecuritySettings extends StatelessWidget {
  const SecuritySettings({super.key});

  static String? passkeysLabel(BackupState state) => switch (state.passkeys) {
    null => null,
    [] => 'None',
    [_] => '1 on this account',
    final passkeys => '${passkeys.length} on this account',
  };

  static String? backupLabel(BackupState state) => switch (state.status) {
    BackupStatus.backedUp => 'On',
    BackupStatus.notBackedUp => 'Off',
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BackupCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Security'),
        GroupCard(
          children: [
            LinkRow(
              icon: Icons.key_outlined,
              title: 'Passkeys',
              value: passkeysLabel(state),
              onTap: () => PasskeysScreen.open(context),
            ),
            LinkRow(
              icon: Icons.restore_rounded,
              title: 'Account backup',
              value: backupLabel(state),
              onTap: () => BackupScreen.open(context),
            ),
          ],
        ),
      ],
    );
  }
}
