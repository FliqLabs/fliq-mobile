import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/wordmark.dart';
import '../../domain/entities/passcode_attempt.dart';
import '../cubit/app_lock_cubit.dart';
import '../widgets/biometric_icon.dart';
import '../widgets/passcode_field.dart';

/// Covers the app until the fingerprint or the passcode opens it.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onForgot});

  /// Signs out and clears the lock. Signing back in with the passkey loses nothing.
  final VoidCallback onForgot;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? _message;
  Timer? _ticker;

  AppLockCubit get _lock => context.read<AppLockCubit>();

  @override
  void initState() {
    super.initState();
    _tick();
    if (_lock.state.usesBiometrics) WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometrics());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  bool get _waiting => _lock.state.waitUntil?.isAfter(_lock.now()) ?? false;

  /// Counts down once a second while too many wrong tries make typing wait.
  void _tick() {
    _ticker?.cancel();
    if (!_waiting) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {});
      if (!_waiting) timer.cancel();
    });
  }

  Future<void> _tryBiometrics() async {
    if (!mounted) return;
    await _lock.unlockWithBiometrics();
  }

  Future<void> _typed(String digits) async {
    final attempt = await _lock.check(digits);
    if (!mounted) return;
    setState(
      () => _message = switch (attempt) {
        PasscodeWrong(:final left) => 'Wrong passcode. $left ${left == 1 ? 'try' : 'tries'} left.',
        PasscodeUnlocked() || PasscodeWait() => null,
      },
    );
    if (attempt is PasscodeWait) _tick();
  }

  String _status() {
    final until = _lock.state.waitUntil;
    if (until == null || !until.isAfter(_lock.now())) return _message ?? '';
    final seconds = (until.difference(_lock.now()).inMilliseconds / 1000).ceil();
    return 'Too many tries. Try again in ${seconds}s.';
  }

  void _confirmForgot() {
    final canReset = _lock.state.hasPasscode;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                canReset ? 'Sign out to reset your passcode?' : 'Sign out to reset the lock?',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign back in with your passkey. Your money and your name stay yours.',
                style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Sign out',
                onPressed: () {
                  Navigator.of(sheet).pop();
                  widget.onForgot();
                },
              ),
              const SizedBox(height: 10),
              PrimaryButton(label: 'Cancel', filled: false, onPressed: () => Navigator.of(sheet).pop()),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppLockCubit>().state;
    final waiting = _waiting;
    // A lock the phone can no longer open (its fingerprint and screen lock were removed) still has a way out.
    final stuck = state.usesBiometrics && !state.hasPasscode && !state.canAuthenticate;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.onboardingGround),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                const Spacer(),
                const Wordmark(size: 40),
                const SizedBox(height: 14),
                const Text(
                  'fliq is locked',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                ),
                if (state.hasPasscode) ...[
                  const SizedBox(height: 40),
                  PasscodeField(onComplete: _typed, autofocus: !state.usesBiometrics, enabled: !waiting),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 20,
                    child: Text(_status(), style: const TextStyle(fontSize: 14, color: AppColors.warning)),
                  ),
                ],
                const Spacer(),
                if (state.usesBiometrics && !stuck)
                  PrimaryButton(
                    label: 'Unlock with ${state.kind.name}',
                    icon: biometricIcon(state.kind),
                    onPressed: _tryBiometrics,
                  ),
                if (state.hasPasscode || stuck) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _confirmForgot,
                    child: Text(
                      state.hasPasscode ? 'Forgot passcode?' : "Can't unlock?",
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the recents screen and the moment between apps show while the lock is on.
class PrivacyCover extends StatelessWidget {
  const PrivacyCover({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(gradient: AppColors.onboardingGround),
    child: Center(child: Wordmark(size: 40)),
  );
}
