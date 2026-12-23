import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../cash_out/domain/repositories/payout_accounts_repository.dart';
import '../../../cash_out/presentation/cubit/account_entry_cubit.dart';
import '../../../cash_out/presentation/widgets/country_chips.dart';
import '../../../cash_out/presentation/widgets/find_account_fields.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/entities/send_method.dart';

/// Settings, Add account: type the number, the bank finds itself and confirms the name, save it. Nothing is paid.
/// Pops with the saved account. As the iPhone's AddAccountView.
class AddAccountScreen extends StatelessWidget {
  const AddAccountScreen({super.key, this.nigeriaOnly = false, this.title = 'Add account'});

  /// Top-ups refund in naira, so that screen only offers Nigeria.
  final bool nigeriaOnly;
  final String title;

  static Future<SavedBank?> open(BuildContext context, {bool nigeriaOnly = false, String title = 'Add account'}) =>
      Navigator.of(context).push<SavedBank>(
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => AccountEntryCubit(getIt<PayoutAccountsRepository>())..load(),
            child: AddAccountScreen(nigeriaOnly: nigeriaOnly, title: title),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AccountEntryCubit>();
    return BlocBuilder<AccountEntryCubit, AccountEntryState>(
      buildWhen: (before, now) =>
          before.country != now.country ||
          before.method != now.method ||
          (before.verified == null) != (now.verified == null) ||
          before.isSaving != now.isSaving,
      builder: (context, state) => FliqScreen(
        title: title,
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            if (!nigeriaOnly) ...[
              const SizedBox(height: 20),
              CountryChips(selected: state.country, onSelect: (country) => unawaited(cubit.chooseCountry(country))),
            ],
            if (SendMethod.methodsFor(state.country).length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _KindPicker(selected: state.method, onSelect: cubit.chooseMethod),
              ),
            FindAccountFields(key: ValueKey('${state.country.code}-${state.method.name}')),
          ],
        ),
        bottom: PrimaryButton(
          label: 'Save account',
          isLoading: state.isSaving,
          onPressed: state.verified == null
              ? null
              : () async {
                  final navigator = Navigator.of(context);
                  final saved = await cubit.save();
                  if (saved != null && navigator.mounted) navigator.pop(saved);
                },
        ),
      ),
    );
  }
}

/// Bank account or mobile money, as the iPhone's segmented picker.
class _KindPicker extends StatelessWidget {
  const _KindPicker({required this.selected, required this.onSelect});

  final SendMethod selected;
  final ValueChanged<SendMethod> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    height: 36,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(color: context.colors.wash(0.08), borderRadius: BorderRadius.circular(9)),
    child: Row(
      children: [
        for (final (method, label) in const [
          (SendMethod.bank, 'Bank account'),
          (SendMethod.mobileMoney, 'Mobile money'),
        ])
          Expanded(
            child: Pressable(
              scale: 0.98,
              onTap: () => onSelect(method),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: method == selected ? context.colors.surfaceRaised : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: method == selected ? FontWeight.w600 : FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
