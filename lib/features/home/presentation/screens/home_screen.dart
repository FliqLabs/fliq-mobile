import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/wordmark.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../activity/presentation/widgets/activity_detail_sheet.dart';
import '../../../add_money/presentation/widgets/add_money_choice.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../earn/presentation/cubit/earn_cubit.dart';
import '../../../flight/presentation/cubit/flight_cubit.dart';
import '../../../flight/presentation/widgets/flight_pill.dart';
import '../../../plan/presentation/cubit/plan_cubit.dart';
import '../../../plan/presentation/screens/plus_sheet.dart';
import '../../../plan/presentation/widgets/plus_marks.dart';
import '../../../root/presentation/screens/root_screen.dart';
import '../cubit/home_cubit.dart';
import '../widgets/arrival_banner.dart';
import '../widgets/balance_view.dart';
import '../widgets/home_cards.dart';
import '../widgets/people_row.dart';
import '../widgets/recent_activity.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The panel under the status bar is dark glass in both modes, so its icons stay light.
      value: AppTheme.overlayFor(context.colors)
          .copyWith(statusBarIconBrightness: Brightness.light, statusBarBrightness: Brightness.dark),
      child: Scaffold(
        body: Ground(
          child: SafeArea(
            // The glass panel runs edge to edge from the top of the screen; it takes the status bar's room itself.
            top: false,
            child: BlocListener<ActivityCubit, ActivityState>(
              listener: (context, activity) => FlightCubit.maybeOf(context)?.sync(activity.lines),
              child: BlocBuilder<HomeCubit, HomeState>(
                builder: (context, state) => Stack(
                  children: [
                    RefreshIndicator(
                      color: context.colors.textPrimary,
                      backgroundColor: context.colors.surface,
                      edgeOffset: safeTop,
                      onRefresh: () =>
                          Future.wait([context.read<HomeCubit>().refresh(), context.read<ActivityCubit>().refresh()]),
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 12),
                        children: [
                          _WalletPanel(state: state, safeTop: safeTop),
                          const SizedBox(height: 20),
                          _Cards(state: state),
                          const SizedBox(height: 28),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                PeopleRow(onOpen: (route, {extra}) => _open(context, route, extra: extra)),
                                const RecentActivity(),
                              ],
                            ),
                          ),
                          if (state.error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 24),
                              child: Text(
                                state.error!,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 14, color: context.colors.warning),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: safeTop + 8,
                      left: 0,
                      right: 0,
                      child: Center(child: ArrivalBanner(usd: state.arrivedUsd)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The top of Home is one glass panel (23 Dec 2026), as on the iPhone: edge to edge from the top of the screen down
/// past the two buttons, with the header, the balance, the rate, Add money and Send on it, and 64 point bottom
/// corners. It stays dark glass in light mode too, so everything on it takes the dark colours.
class _WalletPanel extends StatelessWidget {
  const _WalletPanel({required this.state, required this.safeTop});

  final HomeState state;
  final double safeTop;

  static const cornerRadius = 64.0;

  /// The same dark tint in both modes, so the panel is the one deep glass whatever the page behind it.
  static const tint = Color(0x99000000);

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(bottom: Radius.circular(cornerRadius));
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => GlassSurface(
          borderRadius: radius,
          tint: tint,
          highlight: 0.16,
          child: Stack(
            children: [
              // The light the inspo has: a soft highlight in the top left corner and a sheen that fades out by the
              // buttons, so the panel is not one flat shade.
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment(0, 0.4),
                                colors: [Color(0x12FFFFFF), Color(0x00FFFFFF)],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -120,
                          top: -140,
                          child: Container(
                            width: 320,
                            height: 320,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [Color(0x1FFFFFFF), Color(0x00FFFFFF)]),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: safeTop, bottom: 52),
                child: Column(
                  children: [
                    const _Header(),
                    const SizedBox(height: 64),
                    BalanceView(state: state, onToggleHidden: context.read<HomeCubit>().toggleHidden),
                    const SizedBox(height: 52),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(label: 'Add money', icon: 'plus', onPressed: () => _addMoney(context)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PrimaryButton(
                              label: 'Send',
                              icon: 'paperplane',
                              filled: false,
                              onPressed: () => _open(context, Routes.send),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    return HomeCards(
      history: context.watch<ActivityCubit>().state.items,
      hidesBalance: state.hidesBalance,
      fliqName: user?.fliqName,
      nairaPerDollar: state.balance?.nairaPerDollar,
      onSend: () => _open(context, Routes.send),
      onGetPaid: () => _open(context, Routes.receive),
      earn: context.watch<EarnCubit>().state.overview,
      onEarn: () => RootTabs.select(context, RootTab.earn),
      plan: PlanCubit.maybeOf(context) == null ? null : context.watch<PlanCubit>().state.overview,
      onPlus: () => PlusSheet.show(context),
    );
  }
}

Future<void> _addMoney(BuildContext context) async {
  final route = await AddMoneyChoice.show(context);
  if (route != null && context.mounted) await _open(context, route);
}

Future<void> _open(BuildContext context, String route, {Object? extra}) async {
  final home = context.read<HomeCubit>();
  final activity = context.read<ActivityCubit>();
  await context.push(route, extra: extra);
  await Future.wait([home.refresh(), activity.refresh()]);
}

/// The name, or money on its way where the name is, as on the iPhone.
class _Middle extends StatelessWidget {
  const _Middle();

  @override
  Widget build(BuildContext context) {
    final flight = FlightCubit.maybeOf(context);
    if (flight == null) return const _Brand();
    return BlocBuilder<FlightCubit, FlightState>(
      bloc: flight,
      buildWhen: (old, now) => old.isOnHome != now.isOnHome,
      builder: (context, state) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: state.isOnHome
            ? FlightPill(
                key: const ValueKey('flight'),
                hidesAmount: context.select((HomeCubit home) => home.state.hidesBalance),
                onTap: () => _openFlight(context, flight),
              )
            : const _Brand(),
      ),
    );
  }

  /// The pill's row in Activity, or Activity itself if the row isn't in yet.
  static void _openFlight(BuildContext context, FlightCubit flight) {
    final line = context.read<ActivityCubit>().state.lines.where(flight.shows).firstOrNull;
    if (line != null) {
      ActivityDetailSheet.show(context, line);
    } else if (!RootTabs.select(context, RootTab.activity)) {
      context.push(Routes.activity);
    }
  }
}

/// The wordmark, with the Plus tag beside it once the person is a member.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final plan = PlanCubit.maybeOf(context);
    final isOn = plan == null ? false : context.select((PlanCubit plan) => plan.state.isOn);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Wordmark(),
        if (isOn) ...[const SizedBox(width: 6), const PlusTag()],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Row(
        children: [
          Pressable(
            onTap: () => context.push(Routes.settings),
            child: user?.photoUrl == null
                ? Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
                    child: FliqIcon('person.fill', size: 18, color: context.colors.textSecondary),
                  )
                : PersonAvatar(name: user!.displayName ?? 'f', photoUrl: user.photoUrl, size: 36),
          ),
          const Spacer(),
          const _Middle(),
          const Spacer(),
          Pressable(
            onTap: () => context.push(Routes.receive),
            child: SizedBox.square(
              dimension: 32,
              child: FliqIcon('qrcode', size: 22, color: context.colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
