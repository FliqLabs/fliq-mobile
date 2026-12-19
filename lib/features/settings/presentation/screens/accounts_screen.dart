import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/sheet_row.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/account_card.dart';
import '../widgets/add_account_field.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  static Future<void> open(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: const AccountsScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => FliqScreen(
        title: 'Your accounts',
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              children: [
                const SectionLabel('Yours'),
                if (state.ownBank case final own?)
                  AccountCard(bank: own, badge: 'Default', onTap: () => _options(context, own))
                else
                  const _Note('Add your own account so cashing out is one tap. Tap a saved one to make it yours.'),
                const SectionLabel('Saved'),
                if (state.otherBanks.isEmpty) const _Note('Accounts you pay show up here.'),
                for (final bank in state.otherBanks) AccountCard(bank: bank, onTap: () => _options(context, bank)),
                if (state.error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error, style: TextStyle(fontSize: 14, color: context.colors.warning)),
                  ),
              ],
            ),
            Positioned(
              right: 16,
              bottom: 12,
              child: Pressable(
                onTap: () => _add(context),
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: ShapeDecoration(
                    color: context.colors.inverse,
                    shape: const StadiumBorder(),
                    shadows: [BoxShadow(color: context.colors.shadow, blurRadius: 30, offset: const Offset(0, 10))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FliqIcon('plus', size: 18, color: context.colors.onInverse),
                      const SizedBox(width: 6),
                      Text(
                        'Add account',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.onInverse),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _add(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => BlocProvider.value(
        value: cubit,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(sheet).bottom + 24),
          child: BlocConsumer<SettingsCubit, SettingsState>(
            listenWhen: (before, now) => before.isSaving && !now.isSaving && now.error == null,
            listener: (_, _) => Navigator.of(sheet).pop(),
            builder: (_, state) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Add a bank account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                  'Type the account number. We find the bank.',
                  style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
                ),
                const SizedBox(height: 10),
                AddAccountField(state: state),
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
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  InstitutionLogo(name: bank.bankName, logoKey: bank.logoKey, size: 44),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Names.titleCase(bank.accountName),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${bank.bankName} ···${bank.last4}',
                          style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Glass(
                radius: 24,
                child: Column(
                  children: [
                    if (!bank.isOwn) ...[
                      SheetRow(
                        title: 'This is my account',
                        detail: 'Shown first, and used for refunds',
                        mark: FliqIcon('person', size: 24, color: context.colors.textPrimary),
                        onTap: () {
                          Navigator.of(sheet).pop();
                          cubit.makeOwn(bank);
                        },
                      ),
                      const SheetDivider(),
                    ],
                    SheetRow(
                      title: 'Remove',
                      detail: 'You can add it again any time',
                      mark: FliqIcon('trash', size: 24, color: context.colors.danger),
                      onTap: () {
                        Navigator.of(sheet).pop();
                        cubit.remove(bank);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(14)),
    child: Text(text, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
  );
}
