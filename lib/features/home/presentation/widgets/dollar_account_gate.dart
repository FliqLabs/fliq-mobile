import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/session_cubit.dart';
import '../cubit/dollar_account_cubit.dart';
import '../screens/dollar_account_gate_screen.dart';

/// Sits above the app's navigator, under the lock. Once someone is signed in with a name, it asks the server which
/// account they are on, and covers Home with the set-up screen while there is no dollar account. Signing out forgets
/// the answer, so the next account is asked afresh.
class DollarAccountGate extends StatefulWidget {
  const DollarAccountGate({super.key, required this.child});

  final Widget child;

  /// Signed in and past onboarding.
  static bool inApp(SessionState session) => session is SignedIn && (session.user?.hasName ?? false);

  @override
  State<DollarAccountGate> createState() => _DollarAccountGateState();
}

class _DollarAccountGateState extends State<DollarAccountGate> {
  @override
  void initState() {
    super.initState();
    // Already signed in when the gate comes up (a warm start): ask now, not only on the next change.
    if (DollarAccountGate.inApp(context.read<SessionCubit>().state)) context.read<DollarAccountCubit>().check();
  }

  @override
  Widget build(BuildContext context) {
    final needed = context.select<DollarAccountCubit, bool>((cubit) => cubit.state.needsSetUp);
    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (before, now) => DollarAccountGate.inApp(before) != DollarAccountGate.inApp(now),
      listener: (context, session) {
        final cubit = context.read<DollarAccountCubit>();
        if (DollarAccountGate.inApp(session)) {
          cubit.check();
        } else {
          cubit.reset();
        }
      },
      child: Stack(
        children: [
          ExcludeFocus(
            excluding: needed,
            child: ExcludeSemantics(
              excluding: needed,
              child: IgnorePointer(ignoring: needed, child: widget.child),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: needed ? const DollarAccountGateScreen() : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
