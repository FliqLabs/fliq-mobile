import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/grouped.dart';
import '../cubit/devices_cubit.dart';
import '../screens/devices_screen.dart';

/// Settings > Security > Devices and sessions, with how many are signed in.
class DevicesRow extends StatelessWidget {
  const DevicesRow({super.key});

  static String? label(DevicesState state) => switch (state.sessions) {
    null || [] => null,
    final sessions => '${sessions.length} signed in',
  };

  @override
  Widget build(BuildContext context) => LinkRow(
    icon: Icons.smartphone_rounded,
    title: 'Devices and sessions',
    value: label(context.watch<DevicesCubit>().state),
    onTap: () => DevicesScreen.open(context),
  );
}
