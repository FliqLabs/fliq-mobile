import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../bloc/session_cubit.dart';
import '../bloc/sign_in_cubit.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignInCubit, SignInState>(
      listenWhen: (before, now) => before.user != now.user && now.user != null,
      listener: (context, state) => context.read<SessionCubit>().signedIn(state.user!),
      builder: (context, state) => Scaffold(
        body: Ground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: state.step == SignInStep.email ? _EmailStep(state: state) : _LinkStep(state: state),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmailStep extends StatelessWidget {
  const _EmailStep({required this.state});

  final SignInState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    return Column(
      key: const ValueKey(SignInStep.email),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Title('Sign in'),
        const _Subtitle("We'll email you a one-time link. No password needed."),
        const SizedBox(height: 28),
        TextField(
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          onChanged: cubit.emailChanged,
          onSubmitted: (_) => cubit.sendLink(),
          decoration: const InputDecoration(hintText: 'you@example.com'),
        ),
        _Error(state.error),
        const Spacer(),
        PrimaryButton(
          label: 'Email me a link',
          isLoading: state.isBusy,
          onPressed: state.emailLooksValid ? cubit.sendLink : null,
        ),
      ],
    );
  }
}

class _LinkStep extends StatelessWidget {
  const _LinkStep({required this.state});

  final SignInState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    return Column(
      key: const ValueKey(SignInStep.linkSent),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Title('Check your email'),
        _Subtitle('We sent a sign-in link to ${state.email.trim()}. Copy it, then paste it here.'),
        _Error(state.error),
        const Spacer(),
        PrimaryButton(
          label: 'Paste link',
          icon: Icons.content_paste_rounded,
          isLoading: state.isBusy,
          onPressed: () async {
            final pasted = await Clipboard.getData(Clipboard.kTextPlain);
            await cubit.useLink(pasted?.text ?? '');
          },
        ),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Use a different email', filled: false, onPressed: cubit.changeEmail),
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

class _Error extends StatelessWidget {
  const _Error(this.message);

  final String? message;

  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(message!, style: const TextStyle(fontSize: 14, color: AppColors.warning)),
        );
}
