import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/google_mark.dart';
import '../../../../core/widgets/pressable.dart';
import '../bloc/session_cubit.dart';
import '../bloc/welcome_cubit.dart';
import '../widgets/welcome_video.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.playsVideo = true});

  final bool playsVideo;

  /// The welcome sits on a dark video, so it stays dark in every appearance.
  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.dark,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayFor(FliqColors.dark),
      child: Builder(builder: _build),
    ),
  );

  Widget _build(BuildContext context) {
    return BlocConsumer<WelcomeCubit, WelcomeState>(
      listenWhen: (before, now) => before.user != now.user && now.user != null,
      listener: (context, state) => context.read<SessionCubit>().signedIn(state.user!),
      builder: (context, state) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            _Backdrop(playsVideo: playsVideo),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 0, 26, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Container(
                      width: 52,
                      height: 52,
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0x24FFFFFF)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      'Money without\nborders',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.8,
                        height: 1.15,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Any chain. Any bank or mobile money.\nBest live rates, in seconds.',
                      style: TextStyle(fontSize: 16, height: 1.45, color: context.colors.textSecondary),
                    ),
                    const SizedBox(height: 34),
                    _PasskeyButton(
                      isWorking: state.working == SignInMethod.passkey,
                      enabled: !state.isWorking,
                      onTap: context.read<WelcomeCubit>().continueWithPasskey,
                    ),
                    const SizedBox(height: 12),
                    _GoogleButton(
                      isWorking: state.working == SignInMethod.google,
                      enabled: !state.isWorking,
                      onTap: context.read<WelcomeCubit>().continueWithGoogle,
                    ),
                    Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      width: double.infinity,
                      padding: const EdgeInsets.only(top: 8),
                      alignment: Alignment.center,
                      child: Text(
                        state.message ?? '',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.colors.danger),
                      ),
                    ),
                    Center(
                      child: Pressable(
                        onTap: state.isWorking ? null : () => context.push(Routes.email),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(
                            'Use email instead',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: context.colors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.playsVideo});

  final bool playsVideo;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.62;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          WelcomeVideo(plays: playsVideo),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.45, 1],
                colors: [Color(0x40000000), Color(0x1A000000), Colors.black],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasskeyButton extends StatelessWidget {
  const _PasskeyButton({required this.isWorking, required this.enabled, required this.onTap});

  final bool isWorking;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF0B0B14);
    return Pressable(
      scale: 0.97,
      onTap: enabled ? onTap : null,
      child: Container(
        height: 58,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: const ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isWorking)
              const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: ink))
            else
              const FliqIcon('touchid', size: 22, color: ink),
            const SizedBox(width: 12),
            const Text(
              'Continue with passkey',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// The passkey button's quieter twin: clear glass with an outline, so the passkey stays the first choice.
class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.isWorking, required this.enabled, required this.onTap});

  final bool isWorking;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      scale: 0.97,
      onTap: enabled ? onTap : null,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(29),
        tint: c.clearGlass,
        outline: c.wash(0.35),
        highlight: 0.3,
        child: SizedBox(
          height: 58,
          width: double.infinity,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isWorking)
                  SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.textPrimary))
                else
                  const GoogleMark(size: 22),
                const SizedBox(width: 12),
                Text(
                  'Continue with Google',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
