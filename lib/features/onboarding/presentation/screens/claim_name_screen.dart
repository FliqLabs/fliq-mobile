import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../domain/entities/fliq_name.dart';
import '../cubit/claim_name_cubit.dart';

class ClaimNameScreen extends StatelessWidget {
  const ClaimNameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClaimNameCubit, ClaimNameState>(
      listenWhen: (before, now) => before.finished != now.finished && now.finished != null,
      listener: (context, state) => context.read<SessionCubit>().signedIn(state.finished!),
      builder: (context, state) => Scaffold(
        body: Ground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: state.step == ClaimStep.name ? _NameStep(state: state) : _ProfileStep(state: state),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NameStep extends StatelessWidget {
  const _NameStep({required this.state});

  final ClaimNameState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClaimNameCubit>();
    return Column(
      key: const ValueKey(ClaimStep.name),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Title('Claim your name'),
        const _Subtitle('Pay and get paid by it, anywhere on fliq'),
        const SizedBox(height: 40),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text(
              '@',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: AppColors.textTertiary),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: TextField(
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: FliqName.maxLength,
                textInputAction: TextInputAction.done,
                onChanged: cubit.textChanged,
                onSubmitted: (_) => cubit.claim(),
                cursorColor: AppColors.textPrimary,
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'yourname',
                  hintStyle: TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: AppColors.textDisabled),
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
          ],
        ),
        const SizedBox(height: 16),
        _StatusChip(status: state.status),
        const SizedBox(height: 10),
        Text(_hint(state), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        const Spacer(),
        PrimaryButton(
          label: state.isWorking ? 'Claiming' : 'Continue',
          isLoading: state.isWorking,
          onPressed: state.canClaim ? cubit.claim : null,
        ),
      ],
    );
  }

  static String _hint(ClaimNameState state) {
    if (state.isWorking) return 'Creating your account. This can take up to a minute.';
    return switch (state.status) {
      NameStatus.invalid || NameStatus.taken => 'Letters, digits and hyphens, up to ${FliqName.maxLength}',
      NameStatus.checking => ' ',
      _ => 'Free · yours for life · one tap to claim',
    };
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final NameStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = switch (status) {
      NameStatus.empty || NameStatus.invalid => (null, null, AppColors.textTertiary),
      NameStatus.checking => ('Checking', Icons.hourglass_top_rounded, AppColors.textMuted),
      NameStatus.available => ('Available', Icons.check_circle_rounded, AppColors.confirmed),
      NameStatus.taken => ('Taken', Icons.cancel_rounded, AppColors.danger),
      NameStatus.unreachable => ("Can't check right now", Icons.wifi_off_rounded, AppColors.warning),
    };
    if (label == null) return const SizedBox(height: 22);
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _ProfileStep extends StatelessWidget {
  const _ProfileStep({required this.state});

  final ClaimNameState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClaimNameCubit>();
    final claimed = state.claimed?.fliqName?.split('.').first;
    return Column(
      key: const ValueKey(ClaimStep.profile),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(claimed == null ? 'Your name' : '@$claimed is yours'),
        const _Subtitle('Add the name people you pay will see next to it.'),
        const SizedBox(height: 28),
        TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onChanged: cubit.displayNameChanged,
          onSubmitted: (_) => cubit.finish(),
          decoration: const InputDecoration(hintText: 'Your full name'),
        ),
        const Spacer(),
        PrimaryButton(
          label: 'Continue',
          isLoading: state.isWorking,
          onPressed: state.displayName.trim().isEmpty ? null : cubit.finish,
        ),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Skip for now', filled: false, onPressed: state.isWorking ? null : cubit.skip),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.4));
}

class _Subtitle extends StatelessWidget {
  const _Subtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(text, style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
  );
}
