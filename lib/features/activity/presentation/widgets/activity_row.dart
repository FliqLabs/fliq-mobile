import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/entities/activity_words.dart';

class ActivityRow extends StatelessWidget {
  const ActivityRow({super.key, required this.item, this.onTap, this.showsDivider = true});

  static final _day = DateFormat('d MMM');

  final ActivityItem item;
  final VoidCallback? onTap;
  final bool showsDivider;

  @override
  Widget build(BuildContext context) => ListRow(
    title: ActivityWords.title(item),
    subtitle: '${ActivityWords.status(item.status)} · ${_day.format(item.at.toLocal())}',
    leading: item.kind == ActivityKind.deposit
        ? const RoundMark(child: Icon(Icons.south_rounded, size: 20))
        : PersonAvatar(name: item.partyName, photoUrl: item.photoUrl),
    trailing: Text(
      ActivityWords.amount(item),
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: item.isStopped
            ? AppColors.textTertiary
            : item.isIncoming
            ? AppColors.confirmed
            : AppColors.textPrimary,
        decoration: item.isStopped ? TextDecoration.lineThrough : null,
      ),
    ),
    onTap: onTap,
    showsDivider: showsDivider,
  );
}
