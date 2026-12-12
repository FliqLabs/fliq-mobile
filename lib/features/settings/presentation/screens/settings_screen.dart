import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/presentation/widgets/send_lists.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/add_account_field.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      extendBodyBehindAppBar: true,
      body: Ground(
        child: SafeArea(
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, state) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                const _Profile(),
                const SectionHeader('Yours'),
                if (state.ownBank case final own?)
                  BankRow(bank: own, onTap: () {}, showsDivider: false)
                else
                  const _Note('Hold a saved account below and pick This is my account. Refunds go there.'),
                const SectionHeader('Saved'),
                if (state.otherBanks.isEmpty) const _Note('Accounts you pay show here.'),
                for (final bank in state.otherBanks)
                  BankRow(bank: bank, onTap: () => _options(context, bank), onLongPress: () => _options(context, bank)),
                const SectionHeader('Add a bank account'),
                AddAccountField(state: state),
                if (state.error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error, style: const TextStyle(fontSize: 14, color: AppColors.warning)),
                  ),
                const SizedBox(height: 28),
                ListRow(
                  title: 'Sign out',
                  leading: const RoundMark(child: Icon(Icons.logout_rounded, color: AppColors.danger)),
                  onTap: context.read<SessionCubit>().signOut,
                  showsDivider: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _options(BuildContext context, SavedBank bank) {
    final cubit = context.read<SettingsCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheet,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: InstitutionLogo(name: bank.bankName, logoKey: bank.logoKey, size: 32),
              title: Text(Names.titleCase(bank.accountName)),
              subtitle: Text('${bank.bankName} · ${bank.last4}'),
            ),
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: const Text('This is my account'),
              subtitle: const Text('Shown first, and used for refunds'),
              onTap: () {
                Navigator.of(sheet).pop();
                cubit.makeOwn(bank);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
              title: const Text('Remove', style: TextStyle(color: AppColors.danger)),
              onTap: () {
                Navigator.of(sheet).pop();
                cubit.remove(bank);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    final name = user?.displayName ?? user?.fliqName ?? 'You';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          PersonAvatar(name: name, photoUrl: user?.photoUrl, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Names.titleCase(name), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                if (user?.fliqName case final handle?)
                  Text('@$handle', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
  );
}
