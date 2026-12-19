import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/grouped.dart';
import '../cubit/backup_cubit.dart';
import '../screens/backup_screen.dart';
import '../screens/passkeys_screen.dart';

/// Settings' "Security" group: the passkeys on the account, and how a new phone gets back in.
class SecuritySettings extends StatelessWidget {
  const SecuritySettings({super.key, this.more = const []});

  /// Rows other features add to the group, such as Devices and sessions.
  final List<Widget> more;

  static String? passkeysLabel(BackupState state) => switch (state.passkeys) {
    null => null,
    [] => 'None',
    [_] => '1 on this account',
    final passkeys => '${passkeys.length} on this account',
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
              icon: 'person.badge.key',
              title: 'Passkeys',
              value: passkeysLabel(state),
              onTap: () => PasskeysScreen.open(context),
            ),
            LinkRow(icon: 'clock.arrow.circlepath', title: 'Account backup', onTap: () => BackupScreen.open(context)),
          ],
        ),
      ],
    );
  }
}
