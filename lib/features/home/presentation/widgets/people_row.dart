import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../person/domain/entities/person_payees.dart';

class PeopleRow extends StatelessWidget {
  const PeopleRow({super.key, required this.onOpen});

  final Future<void> Function(String route, {Object? extra}) onOpen;

  @override
  Widget build(BuildContext context) {
    final people = context.watch<ActivityCubit>().state.people;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('People', style: TextStyle(fontSize: 22, color: context.colors.textSecondary)),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _Person(
                  label: 'New',
                  avatar: Glass.circle(
                    size: 56,
                    child: FliqIcon('plus', size: 22, color: context.colors.textPrimary),
                  ),
                  onTap: () => onOpen(Routes.send),
                ),
                for (final item in people)
                  _Person(
                    label: item.partyName.split(' ').first,
                    avatar: PersonAvatar(name: item.partyName, photoUrl: item.photoUrl, size: 56),
                    onTap: () => onOpen(Routes.person, extra: PersonPayees.from(item)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person({required this.label, required this.avatar, required this.onTap});

  final String label;
  final Widget avatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: SizedBox(
      width: 72,
      child: Column(
        children: [
          avatar,
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
          ),
        ],
      ),
    ),
  );
}
