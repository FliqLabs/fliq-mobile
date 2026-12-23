import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/day_title.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../add_money/presentation/widgets/add_money_choice.dart';
import '../../domain/entities/activity_line.dart';
import '../cubit/activity_cubit.dart';
import '../widgets/activity_detail_sheet.dart';
import '../widgets/activity_row.dart';

/// Which rows Activity shows, as the iPhone's All, Mine and Agents chips.
enum ActivityFilter {
  all('All'),
  mine('Mine'),
  agents('Agents');

  const ActivityFilter(this.label);

  final String label;

  bool shows(ActivityLine line) => switch (this) {
    ActivityFilter.all => true,
    ActivityFilter.mine => !line.isAgent,
    ActivityFilter.agents => line.isAgent,
  };
}

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  static List<(String, List<ActivityLine>)> days(List<ActivityLine> lines) {
    final grouped = <DateTime, List<ActivityLine>>{};
    for (final line in lines) {
      grouped.putIfAbsent(DayTitle.day(line.date), () => []).add(line);
    }
    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final day in keys) (DayTitle.of(day), grouped[day]!)];
  }

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  var _filter = ActivityFilter.all;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityCubit>();
    return FliqScreen(
      body: BlocBuilder<ActivityCubit, ActivityState>(
        builder: (context, state) {
          final shown = state.lines.where(_filter.shows).toList();
          return RefreshIndicator(
            color: context.colors.textPrimary,
            backgroundColor: context.colors.surface,
            onRefresh: cubit.refresh,
            child: NotificationListener<ScrollNotification>(
              onNotification: (scroll) {
                if (scroll.metrics.extentAfter < 300) cubit.loadMore();
                return false;
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'Activity',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.52),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: _Filters(picked: _filter, onPick: (filter) => setState(() => _filter = filter)),
                    ),
                  ),
                  if (shown.isEmpty && !state.hasLoaded)
                    const SliverPadding(padding: EdgeInsets.fromLTRB(16, 30, 16, 0), sliver: _Loading())
                  else if (shown.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: _Empty(
                          // As the iPhone on the dollar account: the Add money card, then the way picked.
                          onReceive: () async {
                            final route = await AddMoneyChoice.show(context);
                            if (route != null && context.mounted) await context.push(route);
                          },
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      sliver: SliverList.list(
                        children: [
                          for (final (title, lines) in ActivityScreen.days(shown)) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                              child: Text(title, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
                            ),
                            for (final line in lines)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ActivityRow(line: line, onTap: () => ActivityDetailSheet.show(context, line)),
                              ),
                          ],
                          if (state.isLoading && shown.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.all(20),
                              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            ),
                          if (state.error case final error?)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(error, style: TextStyle(fontSize: 14, color: context.colors.warning)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.picked, required this.onPick});

  final ActivityFilter picked;
  final ValueChanged<ActivityFilter> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (final filter in ActivityFilter.values) ...[
          Semantics(
            button: true,
            selected: filter == picked,
            child: GestureDetector(
              key: ValueKey('activity-filter-${filter.name}'),
              onTap: () => onPick(filter),
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: filter == picked ? c.inverse : c.field,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  filter.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: filter == picked ? c.onInverse : c.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          if (filter != ActivityFilter.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => SliverList.list(
    children: [
      for (var index = 0; index < 5; index++)
        Container(
          height: 68,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(18)),
        ),
    ],
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onReceive});

  final VoidCallback onReceive;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Spacer(),
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: context.colors.surface, shape: BoxShape.circle),
        child: FliqIcon('clock.arrow.circlepath', size: 29, color: context.colors.textTertiary),
      ),
      const SizedBox(height: 14),
      const Text('Nothing yet', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      const SizedBox(height: 14),
      Text(
        'Your first receipt lands here.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
      ),
      const Spacer(),
      PrimaryButton(label: 'Receive', onPressed: onReceive),
    ],
  );
}
