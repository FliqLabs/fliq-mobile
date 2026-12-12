import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/day_title.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../person/domain/entities/person_payees.dart';
import '../../domain/entities/activity_item.dart';
import '../cubit/activity_cubit.dart';
import '../widgets/activity_row.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  static List<(String, List<ActivityItem>)> days(List<ActivityItem> items) {
    final grouped = <DateTime, List<ActivityItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(DayTitle.day(item.at), () => []).add(item);
    }
    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final day in keys) (DayTitle.of(day), grouped[day]!)];
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityCubit>();
    return FliqScreen(
      body: BlocBuilder<ActivityCubit, ActivityState>(
        builder: (context, state) => RefreshIndicator(
          color: Colors.white,
          backgroundColor: AppColors.surface,
          onRefresh: cubit.refresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (scroll) {
              if (scroll.metrics.extentAfter < 300) cubit.loadMore();
              return false;
            },
            child: CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Activity',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.52),
                    ),
                  ),
                ),
                if (state.items.isEmpty && !state.hasLoaded)
                  const SliverPadding(padding: EdgeInsets.fromLTRB(16, 30, 16, 0), sliver: _Loading())
                else if (state.items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: _Empty(onReceive: () => context.push(Routes.receive)),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    sliver: SliverList.list(
                      children: [
                        for (final (title, items) in days(state.items)) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                            child: Text(title, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          ),
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ActivityRow(
                                item: item,
                                timeOnly: true,
                                onTap: switch (PersonPayees.from(item)) {
                                  final person? => () => context.push(Routes.person, extra: person),
                                  null => null,
                                },
                              ),
                            ),
                        ],
                        if (state.isLoading && state.items.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          ),
                        if (state.error case final error?)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(error, style: const TextStyle(fontSize: 14, color: AppColors.warning)),
                          ),
                      ],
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

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => SliverList.list(
    children: [
      for (var index = 0; index < 5; index++)
        Container(
          height: 68,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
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
        decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
        child: const Icon(Icons.history_rounded, size: 29, color: AppColors.textTertiary),
      ),
      const SizedBox(height: 14),
      const Text('Nothing yet', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      const SizedBox(height: 14),
      const Text(
        'Money you add, send and receive shows here.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
      ),
      const Spacer(),
      PrimaryButton(label: 'Receive', onPressed: onReceive),
    ],
  );
}
