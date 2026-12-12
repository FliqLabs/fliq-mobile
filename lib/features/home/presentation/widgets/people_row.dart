import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../person/domain/entities/person_payees.dart';

class PeopleRow extends StatelessWidget {
  const PeopleRow({super.key, required this.onOpen});

  final Future<void> Function(String route, {Object? extra}) onOpen;

  @override
  Widget build(BuildContext context) {
    final people = context.watch<ActivityCubit>().state.people;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader('People'),
          const SizedBox(height: 8),
          SizedBox(
            height: 78,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _Person(
                  label: 'New',
                  avatar: const SizedBox.square(dimension: 48, child: RoundMark(child: Icon(Icons.add_rounded))),
                  onTap: () => onOpen(Routes.send),
                ),
                for (final item in people)
                  _Person(
                    label: item.partyName.split(' ').first,
                    avatar: PersonAvatar(name: item.partyName, photoUrl: item.photoUrl, size: 48),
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
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: SizedBox(
      width: 68,
      child: Column(
        children: [
          avatar,
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    ),
  );
}
