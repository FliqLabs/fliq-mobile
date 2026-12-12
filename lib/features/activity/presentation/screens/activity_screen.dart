import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../person/domain/entities/person_payees.dart';
import '../cubit/activity_cubit.dart';
import '../widgets/activity_row.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      extendBodyBehindAppBar: true,
      body: Ground(
        child: SafeArea(
          child: BlocBuilder<ActivityCubit, ActivityState>(
            builder: (context, state) => RefreshIndicator(
              color: Colors.white,
              backgroundColor: AppColors.surface,
              onRefresh: cubit.refresh,
              child: NotificationListener<ScrollNotification>(
                onNotification: (scroll) {
                  if (scroll.metrics.extentAfter < 300) cubit.loadMore();
                  return false;
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    if (state.hasLoaded && state.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Text(
                          'Money you add, send and receive shows here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
                        ),
                      ),
                    for (final item in state.items)
                      ActivityRow(
                        item: item,
                        onTap: switch (PersonPayees.from(item)) {
                          final person? => () => context.push(Routes.person, extra: person),
                          null => null,
                        },
                      ),
                    if (state.isLoading)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      ),
                    if (state.error case final error?)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(error, style: const TextStyle(fontSize: 14, color: AppColors.warning)),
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
