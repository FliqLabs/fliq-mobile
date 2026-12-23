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

enum RootTab { home, earn, activity }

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

/// Home, Earn and Activity, with the floating tab bar, as on the iPhone. Each tab keeps its place when you come back.
/// Pushed screens cover the whole display, so the bar steps aside for them.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key, this.initial = RootTab.home, this.earnMoves});

  final RootTab initial;
  final EarnMoveFactory? earnMoves;

  static const tabs = [
    FliqTab(label: 'Home', icon: _homeIcon),
    FliqTab(label: 'Earn', icon: _earnIcon),
    FliqTab(label: 'Activity', icon: _activityIcon),
  ];

  static Widget _homeIcon(Color color) => FliqIcon('house.fill', size: FliqTabBar.iconSize, color: color);
  static Widget _earnIcon(Color color) =>
      FliqIcon('chart.line.uptrend.xyaxis', size: FliqTabBar.iconSize, color: color);
  static Widget _activityIcon(Color color) =>
      FliqIcon('clock.arrow.circlepath', size: FliqTabBar.iconSize, color: color);

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  late final _tab = ValueNotifier(widget.initial);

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
  }

  RootTab? _was;

  void _changed() {
    final now = _tab.value;
    // Money taken out of Earn is the person's own: Home shouldn't greet it as money arriving.
    if (_was == RootTab.earn || now == RootTab.earn) context.read<HomeCubit>().expectOwnMoney();
    if (now == RootTab.earn) context.read<EarnCubit>().load();
    if (now == RootTab.activity) context.read<ActivityCubit>().refresh();
    _was = now;
    setState(() {});
  }

  @override
  void dispose() {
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
                  index: _tab.value.index,
                  children: [
                    const HomeScreen(),
                    EarnScreen(
                      hidesBalance: hidesBalance,
                      moves: widget.earnMoves,
                      onAddMoney: _addMoney,
                      onMoved: () => context.read<HomeCubit>()
                        ..expectOwnMoney()
                        ..refresh(),
                    ),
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
                child: FliqTabBar(
                  tabs: RootScreen.tabs,
                  selected: _tab.value.index,
                  compact: _scrolling,
                  onSelect: (index) => _tab.value = RootTab.values[index],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
