import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/app_lock_cubit.dart';
import '../widgets/biometric_icon.dart';
import 'new_passcode_screen.dart';

/// Asked once after onboarding: lock fliq with a fingerprint, a passcode, or not at all.
class SecureFliqScreen extends StatelessWidget {
  const SecureFliqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockCubit>();
    final state = lock.state;
    final biometrics = state.biometricsAvailable;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: context.colors.onboardingGround),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                const Spacer(),
                FliqIcon(biometricIcon(state.kind), size: 67, color: AppColors.brand),
                const SizedBox(height: 28),
                const Text(
                  'Secure fliq',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.6),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Lock the app so only you can open it. Sending money always asks for your ${state.kind.name} too.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
                  ),
                ),
                const Spacer(),
                if (biometrics) ...[
                  PrimaryButton(
                    label: 'Use ${state.kind.name}',
                    icon: biometricIcon(state.kind),
                    onPressed: () => lock.useBiometrics(true),
                  ),
                  const SizedBox(height: 12),
                ],
                PrimaryButton(
                  label: biometrics ? 'Set a passcode instead' : 'Set a passcode',
                  filled: !biometrics,
                  onPressed: () => NewPasscodeScreen.open(context, onSet: lock.setPasscode),
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: lock.skip,
                  child: Text(
                    'Not now',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
