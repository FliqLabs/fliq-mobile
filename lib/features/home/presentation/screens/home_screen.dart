import 'dart:math' as math;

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
import '../../../identity/domain/entities/kyc.dart';
import '../../../identity/presentation/cubit/kyc_cubit.dart';
import '../../../identity/presentation/widgets/verify_identity_sheet.dart';
import '../../../invite/domain/entities/referral.dart';
import '../../../invite/presentation/cubit/invite_cubit.dart';
import '../../../plan/presentation/cubit/plan_cubit.dart';
import '../../../plan/presentation/screens/plus_sheet.dart';
import '../../../root/presentation/screens/root_screen.dart';
import '../../../send/presentation/cubit/send_cubit.dart';
import '../../domain/entities/recent_recipient.dart';
import '../cubit/home_cubit.dart';
import '../widgets/arrival_banner.dart';
import '../widgets/balance_view.dart';
import '../widgets/home_cards.dart';
import '../widgets/recent_activity.dart';
import '../widgets/recipients_view.dart';
import '../widgets/swipe_to_recipients.dart';

/// Home, with Recipients waiting off its left edge: swipe toward the right edge to pull them in. The iPhone's
/// HomeView inside SwipeToRecipients.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.recipientsOpen});

  /// Whether Recipients covers Home, so the tab bar can step aside. Home keeps its own when none is given.
  final ValueNotifier<bool>? recipientsOpen;

  /// How much of Recent shows above the tab bar before scrolling: its heading and about two and a half rows.
  static const recentPeek = 228.0;

  /// The empty Recent card fits whole above the tab bar.
  static const emptyPeek = 264.0;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ValueNotifier<bool>? _own;

  ValueNotifier<bool> get _isOpen => widget.recipientsOpen ?? (_own ??= ValueNotifier(false));

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _pay(BuildContext context, RecentRecipient recipient) => switch (recipient) {
    BankRecipient(:final bank) => _open(context, Routes.cashOut, extra: SendPayees.bank(bank)),
    PersonRecipient(:final person) => _open(context, Routes.person, extra: SendPayees.person(person)),
  };

  @override
  Widget build(BuildContext context) {
    final flight = FlightCubit.maybeOf(context);
    final swipe = SwipeToRecipients(
      isOpen: _isOpen,
      home: const _Home(),
      recipients: (isShown) => RecipientsView(
        isShown: isShown,
        onBack: () => _isOpen.value = false,
        onAdd: () => _open(context, Routes.newAccount),
        onSend: () => _open(context, Routes.send),
        onPay: (recipient) => _pay(context, recipient),
      ),
    );
    if (flight == null) return swipe;
    // Home means Home, even when the send started from Recipients.
    return BlocListener<FlightCubit, FlightState>(
      bloc: flight,
      listenWhen: (old, now) => !old.isAccepted && now.isAccepted,
      listener: (_, _) => _isOpen.value = false,
      child: swipe,
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safeTop = media.padding.top;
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
                builder: (context, state) {
                  final hasFinished = context.select((ActivityCubit activity) => activity.state.recent.isNotEmpty);
                  return Stack(
                    children: [
                      LayoutBuilder(
                        builder: (context, box) {
                          // What the iPhone's GeometryReader measures: the screen less the status bar and the room
                          // kept for the tab bar, so Recent peeks above the bar before any scrolling.
                          final viewport = box.maxHeight - safeTop;
                          final peek = hasFinished ? HomeScreen.recentPeek : HomeScreen.emptyPeek;
                          return RefreshIndicator(
                            color: context.colors.textPrimary,
                            backgroundColor: context.colors.surface,
                            edgeOffset: safeTop,
                            onRefresh: () => Future.wait([
                              context.read<HomeCubit>().refresh(),
                              context.read<ActivityCubit>().refresh(),
                            ]),
                            child: ListView(
                              padding: const EdgeInsets.only(bottom: 12),
                              children: [
                                ConstrainedBox(
                                  constraints: BoxConstraints(minHeight: math.max(0, viewport - peek)),
                                  child: Column(
                                    children: [
                                      _WalletPanel(state: state, safeTop: safeTop),
                                      const SizedBox(height: 20),
                                      _Cards(state: state),
                                      SizedBox(height: hasFinished ? 24 : 14),
                                    ],
                                  ),
                                ),
                                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: RecentActivity()),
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
                          );
                        },
                      ),
                      Positioned(
                        top: safeTop + 13,
                        left: 68,
                        right: 68,
                        child: const Center(child: _FlightOverlay()),
                      ),
                      Positioned(
                        top: safeTop + 8,
                        left: 0,
                        right: 0,
                        child: Center(child: ArrivalBanner(usd: state.arrivedUsd)),
                      ),
                    ],
                  );
                },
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

  /// The iPhone's black 0.6 tint on dark glass. Over the black page it reads as deep glass.
  static const darkTint = Color(0x99000000);

  /// On the white page the iPhone's dark glass still reads as deep charcoal, because the glass itself is dark
  /// (the panel forces the dark scheme). Android's glass is only the tint, so it carries that density itself.
  static const lightTint = Color(0xE6000000);

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(bottom: Radius.circular(cornerRadius));
    final tint = context.colors.isDark ? darkTint : lightTint;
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
                    BalanceView(
                      state: state,
                      onToggleHidden: context.read<HomeCubit>().toggleHidden,
                      onShow: context.read<HomeCubit>().show,
                    ),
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
      onSend: () => _payBank(context),
      onGetPaid: () => _open(context, Routes.fliqName),
      earn: context.watch<EarnCubit>().state.overview,
      onEarn: () => RootTabs.select(context, RootTab.earn),
      plan: PlanCubit.maybeOf(context) == null ? null : context.watch<PlanCubit>().state.overview,
      onPlus: () => PlusSheet.show(context),
      referrals: context.select<InviteCubit?, ReferralOverview?>((invite) => invite?.state.overview),
      onInvite: () => RootTabs.select(context, RootTab.invite) ? null : _open(context, Routes.invite),
      displayName: user?.displayName,
      needsVerify: KycCubit.maybeOf(context) != null && context.watch<KycCubit>().state == KycStatus.required,
      onVerify: () {
        final kyc = context.read<KycCubit>();
        VerifyIdentitySheet.show(context, save: kyc.save, onSaved: kyc.saved);
      },
    );
  }
}

/// "Pay any Nigerian bank": the paste card, then whatever it found.
Future<void> _payBank(BuildContext context) async {
  final pick = await MoneyChoiceCard.show(context, MoneyChoice.paste);
  if (pick != null && context.mounted) await _open(context, pick.route, extra: pick.extra);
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

/// Money on its way, out or in, sits where the name is, and stays there while Home scrolls. The iPhone's flightPill.
class _FlightOverlay extends StatelessWidget {
  const _FlightOverlay();

  @override
  Widget build(BuildContext context) {
    final flight = FlightCubit.maybeOf(context);
    if (flight == null) return const SizedBox.shrink();
    return BlocBuilder<FlightCubit, FlightState>(
      bloc: flight,
      buildWhen: (old, now) => old.isOnHome != now.isOnHome || old.trip?.id != now.trip?.id,
      builder: (context, state) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(animation), child: child),
        ),
        child: state.isOnHome
            ? FlightPill(
                key: ValueKey(state.trip?.id),
                hidesAmount: context.select((HomeCubit home) => home.state.hidesBalance),
                onTap: () => _openFlight(context, flight),
              )
            : const SizedBox.shrink(),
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

/// The wordmark, gone soft while the flight pill sits over it.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final flight = FlightCubit.maybeOf(context);
    final covered = flight != null && context.select<FlightCubit, bool>((flight) => flight.state.isOnHome);
    return AnimatedOpacity(
      opacity: covered ? 0 : 1,
      duration: const Duration(milliseconds: 300),
      child: const Wordmark(),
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
          Semantics(
            button: true,
            label: 'Profile',
            child: Pressable(
              // Profile: Settings opens on the account.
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
          ),
          const Spacer(),
          const _Brand(),
          const Spacer(),
          Semantics(
            button: true,
            label: 'Receive with a QR code',
            child: Pressable(
              onTap: () => context.push(Routes.receive),
              child: SizedBox.square(
                dimension: 32,
                child: FliqIcon('qrcode', size: 22, color: context.colors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
