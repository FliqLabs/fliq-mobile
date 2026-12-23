import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_tab_bar.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../activity/presentation/screens/activity_screen.dart';
import '../../../add_money/presentation/widgets/add_money_choice.dart';
import '../../../earn/presentation/cubit/earn_cubit.dart';
import '../../../earn/presentation/screens/earn_screen.dart';
import '../../../home/presentation/cubit/home_cubit.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../invite/presentation/cubit/invite_cubit.dart';
import '../../../invite/presentation/screens/invite_screen.dart';

enum RootTab { home, earn, invite, activity }

/// Lets anything under the tabs switch to another tab: Home's "See all" and its Earn card.
class RootTabs extends InheritedNotifier<ValueNotifier<RootTab>> {
  const RootTabs({super.key, required ValueNotifier<RootTab> super.notifier, required super.child});

  static ValueNotifier<RootTab>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RootTabs>()?.notifier;

  /// Switches tab. Returns false when there are no tabs here, so the caller can open a screen instead.
  static bool select(BuildContext context, RootTab tab) {
    final tabs = maybeOf(context);
    if (tabs == null) return false;
    tabs.value = tab;
    return true;
  }
}

/// Home, Earn, Invite (while referrals are on) and Activity, with the floating tab bar, as on the iPhone's RootView.
/// Each tab keeps its place when you come back. Pushed screens cover the whole display, and so does Recipients, so
/// the bar steps aside for them.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key, this.initial = RootTab.home, this.earnMoves, this.recipientsOpen});

  final RootTab initial;
  final EarnMoveFactory? earnMoves;

  /// Whether Recipients is swiped in over Home. The screen keeps its own when none is given.
  final ValueNotifier<bool>? recipientsOpen;

  static const _home = FliqTab(label: 'Home', icon: _homeIcon);
  static const _earn = FliqTab(label: 'Earn', icon: _earnIcon);
  static const _invite = FliqTab(label: 'Invite', icon: _inviteIcon);
  static const _activity = FliqTab(label: 'Activity', icon: _activityIcon);

  /// The iPhone's `tabItems`: Home, Earn, Invite only while the referral overview says it is on, then Activity.
  static List<RootTab> tabsFor({required bool invites}) => [
    RootTab.home,
    RootTab.earn,
    if (invites) RootTab.invite,
    RootTab.activity,
  ];

  static FliqTab tab(RootTab tab) => switch (tab) {
    RootTab.home => _home,
    RootTab.earn => _earn,
    RootTab.invite => _invite,
    RootTab.activity => _activity,
  };

  static Widget _homeIcon(Color color) => FliqIcon('house.fill', size: FliqTabBar.iconSize, color: color);
  static Widget _earnIcon(Color color) =>
      FliqIcon('chart.line.uptrend.xyaxis', size: FliqTabBar.iconSize, color: color);
  static Widget _inviteIcon(Color color) => FliqIcon('person.fill', size: FliqTabBar.iconSize, color: color);
  static Widget _activityIcon(Color color) =>
      FliqIcon('clock.arrow.circlepath', size: FliqTabBar.iconSize, color: color);

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  late final _tab = ValueNotifier(widget.initial);
  ValueNotifier<bool>? _ownRecipients;

  ValueNotifier<bool> get _recipients => widget.recipientsOpen ?? (_ownRecipients ??= ValueNotifier(false));

  /// True while a tab's list is being scrolled, so the tab bar shrinks out of the way and grows back after.
  var _scrolling = false;

  bool _onScroll(ScrollNotification scroll) {
    // Only a list that fills the tab, not a row of cards or chips scrolling sideways.
    if (scroll.metrics.axis != Axis.vertical) return false;
    final now = switch (scroll) {
      ScrollStartNotification() || UserScrollNotification(direction: != ScrollDirection.idle) => true,
      ScrollEndNotification() || UserScrollNotification() => false,
      _ => _scrolling,
    };
    if (now != _scrolling) setState(() => _scrolling = now);
    return false;
  }

  @override
  void initState() {
    super.initState();
    _tab.addListener(_changed);
    _recipients.addListener(_recipientsChanged);
  }

  RootTab? _was;

  void _changed() {
    final now = _tab.value;
    // Money taken out of Earn is the person's own: Home shouldn't greet it as money arriving.
    if (_was == RootTab.earn || now == RootTab.earn) context.read<HomeCubit>().expectOwnMoney();
    if (now == RootTab.earn) context.read<EarnCubit>().load();
    if (now == RootTab.invite) context.read<InviteCubit?>()?.load();
    if (now == RootTab.activity) context.read<ActivityCubit>().refresh();
    _was = now;
    setState(() {});
  }

  void _recipientsChanged() => setState(() {});

  @override
  void dispose() {
    _recipients.removeListener(_recipientsChanged);
    _ownRecipients?.dispose();
    _tab.dispose();
    super.dispose();
  }

  Future<void> _addMoney() async {
    final route = await AddMoneyChoice.show(context);
    if (route != null && mounted) await context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    _was ??= _tab.value;
    final media = MediaQuery.of(context);
    final hidesBalance = context.select<HomeCubit, bool>((home) => home.state.hidesBalance);
    final invites = context.select<InviteCubit?, bool>((invite) => invite?.state.overview?.enabled ?? false);
    final tabs = RootScreen.tabsFor(invites: invites);
    // Invite turned off while it was open: Home, rather than a tab that is gone.
    final current = tabs.contains(_tab.value) ? _tab.value : RootTab.home;
    if (current != _tab.value) WidgetsBinding.instance.addPostFrameCallback((_) => _tab.value = current);
    // The bar belongs to the tab roots. Recipients covers Home whole, so it has no bar either.
    final showsBar = !(current == RootTab.home && _recipients.value);
    return RootTabs(
      notifier: _tab,
      child: Scaffold(
        body: Stack(
          children: [
            // Each tab root keeps the bar's room clear above the bottom inset, so its own bottom bar sits above it.
            MediaQuery(
              data: media.copyWith(padding: media.padding.copyWith(bottom: media.padding.bottom + FliqTabBar.reserve)),
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: IndexedStack(
                  index: current.index,
                  children: [
                    HomeScreen(recipientsOpen: _recipients),
                    EarnScreen(
                      hidesBalance: hidesBalance,
                      moves: widget.earnMoves,
                      onAddMoney: _addMoney,
                      onMoved: () => context.read<HomeCubit>()
                        ..expectOwnMoney()
                        ..refresh(),
                    ),
                    if (invites) const InviteScreen(showsBack: false) else const SizedBox.shrink(),
                    const ActivityScreen(),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: media.padding.bottom + FliqTabBar.lift,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  ),
                  child: showsBar
                      ? FliqTabBar(
                          key: const ValueKey('bar'),
                          tabs: [for (final tab in tabs) RootScreen.tab(tab)],
                          selected: tabs.indexOf(current),
                          compact: _scrolling,
                          onSelect: (index) => _tab.value = tabs[index],
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
