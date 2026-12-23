import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/session_cubit.dart';
import '../cubit/app_lock_cubit.dart';
import '../screens/lock_screen.dart';
import '../screens/secure_fliq_screen.dart';

/// Sits above the app's navigator (MaterialApp.builder), so the lock covers every screen, bottom sheet and dialog.
/// Tells the lock when fliq goes to the background and comes back, and hides balances while fliq is off screen.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child, this.holdsSetup = false});

  final Widget child;

  /// True while something under the lock must finish first (the dollar account gate), so the lock's own set-up
  /// cover waits its turn.
  final bool holdsSetup;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  _Layer _layer = _Layer.none;

  /// A new key every time a layer comes up, so one fading out never shares it with the next.
  GlobalKey<NavigatorState> _navigator = GlobalKey();
  AppLifecycleState? _lifecycle = WidgetsBinding.instance.lifecycleState;
  bool _covering = false;

  @override
  void initState() {
    super.initState();
    // Added before the router's own back handling, so Android's back button can't reach the screens under the lock.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<AppLockCubit>();
    switch (state) {
      case AppLifecycleState.paused:
        lock.movedToBackground();
      case AppLifecycleState.resumed:
        lock.cameToForeground();
        if (lock.state.loaded) lock.refreshBiometrics();
      case AppLifecycleState.inactive || AppLifecycleState.hidden || AppLifecycleState.detached:
        break;
    }
    setState(() => _lifecycle = state);
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_covering) return false;
    await _navigator.currentState?.maybePop();
    return true;
  }

  Future<void> _forgot() async {
    final session = context.read<SessionCubit>();
    await context.read<AppLockCubit>().reset();
    await session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final lock = context.watch<AppLockCubit>().state;
    final user = session is SignedIn ? session.user : null;
    // Signed in, past onboarding, or still loading the profile of a session that was already here.
    final inApp = session is SignedIn && (user == null || user.hasName);
    final locked = inApp && lock.loaded && lock.isLocked;
    final setup =
        !locked && session is SignedIn && user != null && user.hasName && lock.needsSetup && !widget.holdsSetup;
    final cover = !locked && lock.isEnabled && _lifecycle != null && _lifecycle != AppLifecycleState.resumed;
    _covering = locked || setup;

    final layer = locked
        ? _Layer.lock
        : setup
        ? _Layer.setup
        : _Layer.none;
    if (layer != _layer) {
      _layer = layer;
      if (layer != _Layer.none) _navigator = GlobalKey();
    }

    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (before, now) => before is! SignedOut && now is SignedOut,
      listener: (context, _) => context.read<AppLockCubit>().signedOut(),
      child: Stack(
        children: [
          ExcludeFocus(
            excluding: _covering,
            child: ExcludeSemantics(
              excluding: _covering || cover,
              child: IgnorePointer(ignoring: _covering, child: widget.child),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: switch (layer) {
                _Layer.none => const SizedBox.shrink(),
                _Layer.lock || _Layer.setup => HeroControllerScope.none(
                  key: ObjectKey(_navigator),
                  child: Navigator(
                    key: _navigator,
                    onGenerateRoute: (_) => PageRouteBuilder<void>(
                      pageBuilder: (_, _, _) => locked ? LockScreen(onForgot: _forgot) : const SecureFliqScreen(),
                    ),
                  ),
                ),
              },
            ),
          ),
          if (cover) const Positioned.fill(child: PrivacyCover()),
        ],
      ),
    );
  }
}

enum _Layer { none, lock, setup }
