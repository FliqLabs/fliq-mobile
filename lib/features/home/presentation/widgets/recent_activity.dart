import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../activity/presentation/widgets/activity_row.dart';
import '../../../person/domain/entities/person_payees.dart';

class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key});

  @override
  Widget build(BuildContext context) {
    final recent = context.watch<ActivityCubit>().state.recent;
    if (recent.isEmpty) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          SectionHeader(
            'Recent',
            trailing: TextButton(
              onPressed: () => context.push(Routes.activity),
              child: const Text('See all', style: TextStyle(color: AppColors.textSecondary)),
            ),
          ),
          for (final (index, item) in recent.indexed)
            ActivityRow(
              item: item,
              showsDivider: index < recent.length - 1,
              onTap: switch (PersonPayees.from(item)) {
                final person? => () => context.push(Routes.person, extra: person),
                null => null,
              },
            ),
        ],
      ),
    );
  }
}
