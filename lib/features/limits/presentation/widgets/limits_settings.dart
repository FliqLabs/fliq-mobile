import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/grouped.dart';
import '../cubit/daily_limit_cubit.dart';
import '../screens/daily_limit_screen.dart';

/// Settings' "Limits" group, as on the iPhone.
class LimitsSettings extends StatelessWidget {
  const LimitsSettings({super.key});

  static String? label(DailyLimitState state) => switch (state.limits) {
    null => null,
    final limits => switch (limits.limitCents) {
      final cents? => DailyLimitScreen.dollars(cents).replaceFirst('.00', ''),
      null => 'Not set',
    },
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DailyLimitCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Limits'),
        GroupCard(
          children: [
            LinkRow(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Your daily limit',
              value: label(state),
              onTap: () => DailyLimitScreen.open(context),
            ),
          ],
        ),
      ],
    );
  }
}
