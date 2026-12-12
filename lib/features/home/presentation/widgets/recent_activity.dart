import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../activity/presentation/widgets/activity_row.dart';
import '../../../person/domain/entities/person_payees.dart';

class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key});

  @override
  Widget build(BuildContext context) {
    final recent = context.watch<ActivityCubit>().state.recent;
    if (recent.isEmpty) return const SizedBox(height: 8);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text('Recent', style: TextStyle(fontSize: 22, color: AppColors.textSecondary)),
              const Spacer(),
              Pressable(
                onTap: () => context.push(Routes.activity),
                child: const Row(
                  children: [
                    Text('See all', style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                    SizedBox(width: 6),
                    Icon(Icons.north_east_rounded, size: 14, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(26)),
          child: Column(
            children: [
              for (final item in recent)
                ActivityRow(
                  item: item,
                  boxed: false,
                  compact: true,
                  onTap: switch (PersonPayees.from(item)) {
                    final person? => () => context.push(Routes.person, extra: person),
                    null => null,
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
