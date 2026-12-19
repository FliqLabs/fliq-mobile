import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/claim_name_cubit.dart';
import '../cubit/own_account_cubit.dart';

class OwnAccountStep extends StatelessWidget {
  const OwnAccountStep({super.key, required this.working});

  final bool working;

  @override
  Widget build(BuildContext context) {
    final onboarding = context.read<ClaimNameCubit>();
    return BlocConsumer<OwnAccountCubit, OwnAccountState>(
      listenWhen: (before, now) => !before.isDone && now.isDone,
      listener: (_, _) => onboarding.finish(),
      builder: (context, state) {
        final cubit = context.read<OwnAccountCubit>();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      const Text(
                        'Where should your\nmoney land?',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1.15),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Add your own account once.\nCashing out becomes one tap.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: context.colors.textSecondary, height: 1.35),
                      ),
                      const SizedBox(height: 32),
                      const _Country(),
                      const SizedBox(height: 10),
                      _Bank(state: state),
                      const SizedBox(height: 10),
                      _Number(state: state, onChanged: cubit.numberChanged),
                      const SizedBox(height: 10),
                      _Confirmation(state: state),
                    ],
                  ),
                ),
              ),
              PrimaryButton(
                label: 'Continue',
                isLoading: state.isSaving || working,
                onPressed: state.canContinue && !working ? cubit.save : null,
              ),
              Pressable(
                onTap: state.isSaving || working ? null : onboarding.finish,
                child: Container(
                  height: 40,
                  margin: const EdgeInsets.only(top: 14, bottom: 8),
                  alignment: Alignment.center,
                  child: Text('Not now', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Country extends StatelessWidget {
  const _Country();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: context.colors.field, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Text('Nigeria', style: TextStyle(fontSize: 16)),
          const Spacer(),
          Text('Kenya soon', style: TextStyle(fontSize: 13, color: context.colors.textTertiary)),
        ],
      ),
    );
  }
}

class _Bank extends StatelessWidget {
  const _Bank({required this.state});

  final OwnAccountState state;

  @override
  Widget build(BuildContext context) {
    final found = state.verified;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: context.colors.field, borderRadius: BorderRadius.circular(14)),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: found == null
            ? Row(
                key: const ValueKey('none'),
                children: [
                  FliqIcon('building.columns', size: 22, color: context.colors.textTertiary),
                  const SizedBox(width: 12),
                  Text(
                    'Your bank, found from the number',
                    style: TextStyle(fontSize: 17, color: context.colors.textTertiary),
                  ),
                ],
              )
            : Row(
                key: ValueKey(found.bankCode),
                children: [
                  InstitutionLogo(name: found.bankName, logoKey: found.logoKey, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      found.bankName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.state, required this.onChanged});

  final OwnAccountState state;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: context.colors.field,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: state.verified == null ? Colors.transparent : context.colors.confirmed),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: OwnAccountState.maxLength,
              onChanged: onChanged,
              cursorColor: context.colors.textPrimary,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                letterSpacing: 2.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: 'Account number',
                hintStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: context.colors.textDisabled),
                counterText: '',
                filled: false,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          Text(
            '${state.number.length}/${OwnAccountState.maxLength}',
            style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation({required this.state});

  final OwnAccountState state;

  @override
  Widget build(BuildContext context) {
    final verified = state.verified;
    final Widget line = switch (state.search) {
      OwnAccountSearch.found when verified != null => Row(
        key: const ValueKey('found'),
        children: [
          FliqIcon('checkmark.circle', size: 18, color: context.colors.confirmed),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(
                text: verified.accountName,
                style: TextStyle(fontWeight: FontWeight.w600, color: context.colors.confirmed),
                children: [
                  TextSpan(
                    text: ' · confirmed by ${verified.bankName}',
                    style: TextStyle(fontWeight: FontWeight.w400, color: context.colors.textTertiary),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      OwnAccountSearch.searching => Row(
        key: const ValueKey('searching'),
        children: [
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 1.6, color: context.colors.textSecondary),
          ),
          const SizedBox(width: 8),
          Text('Finding your bank', style: TextStyle(color: context.colors.textSecondary)),
        ],
      ),
      OwnAccountSearch.notFound => Text(
        "We couldn't find this account. Check the number.",
        key: const ValueKey('missing'),
        style: TextStyle(color: context.colors.warning),
      ),
      _ when state.error != null => Text(
        state.error!,
        key: const ValueKey('error'),
        style: TextStyle(color: context.colors.warning),
      ),
      _ => const SizedBox(key: ValueKey('idle'), height: 18),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontSize: 13),
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: line),
        ),
      ),
    );
  }
}
