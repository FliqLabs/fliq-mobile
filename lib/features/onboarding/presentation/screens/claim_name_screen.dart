import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/aurora.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../invite/presentation/cubit/invite_code_cubit.dart';
import '../cubit/claim_name_cubit.dart';
import '../cubit/own_account_cubit.dart';
import '../widgets/claim_name_step.dart';
import '../widgets/invite_step.dart';
import '../widgets/own_account_step.dart';
import '../widgets/profile_step.dart';

class ClaimNameScreen extends StatelessWidget {
  const ClaimNameScreen({super.key, this.invite, this.ownAccount});

  static const push = Duration(milliseconds: 380);

  final InviteCodeCubit Function()? invite;
  final OwnAccountCubit Function()? ownAccount;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClaimNameCubit, ClaimNameState>(
      listenWhen: (before, now) => before.step != now.step || (before.finished != now.finished && now.finished != null),
      listener: (context, state) {
        if (state.finished != null) return context.read<SessionCubit>().signedIn(state.finished!);
        FocusManager.instance.primaryFocus?.unfocus();
      },
      builder: (context, state) => Scaffold(
        resizeToAvoidBottomInset: true,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: state.step == ClaimStep.ownAccount ? context.colors.ground : context.colors.onboardingGround,
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  opacity: state.step == ClaimStep.ownAccount ? 0 : 1,
                  duration: push,
                  child: Aurora(accent: _accent(context, state)),
                ),
              ),
              SafeArea(
                child: AnimatedSwitcher(
                  duration: push,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => _push(child, animation, state.step),
                  child: switch (state.step) {
                    ClaimStep.name => ClaimNameStep(key: const ValueKey(ClaimStep.name), state: state),
                    ClaimStep.invite => BlocProvider(
                      key: const ValueKey(ClaimStep.invite),
                      create: (_) => invite?.call() ?? getIt<InviteCodeCubit>(),
                      child: const InviteStep(),
                    ),
                    ClaimStep.profile => ProfileStep(key: const ValueKey(ClaimStep.profile), state: state),
                    ClaimStep.ownAccount => BlocProvider(
                      key: const ValueKey(ClaimStep.ownAccount),
                      create: (_) => ownAccount?.call() ?? getIt<OwnAccountCubit>(),
                      child: OwnAccountStep(working: state.isWorking),
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color? _accent(BuildContext context, ClaimNameState state) => switch (state.step) {
    ClaimStep.invite || ClaimStep.profile => context.colors.confirmed,
    ClaimStep.ownAccount => null,
    ClaimStep.name => switch (state.status) {
      NameStatus.available => context.colors.confirmed,
      NameStatus.taken || NameStatus.invalid => context.colors.danger,
      _ => null,
    },
  };

  static Widget _push(Widget child, Animation<double> animation, ClaimStep current) {
    final incoming = child.key == ValueKey(current);
    final slide = incoming
        ? Tween(begin: const Offset(1, 0), end: Offset.zero).animate(animation)
        : Tween(begin: const Offset(-0.3, 0), end: Offset.zero).animate(animation);
    return SlideTransition(
      position: slide,
      child: incoming ? child : FadeTransition(opacity: animation, child: child),
    );
  }
}
