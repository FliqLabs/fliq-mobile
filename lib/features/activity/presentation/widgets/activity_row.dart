import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/entities/activity_words.dart';

class ActivityRow extends StatelessWidget {
  const ActivityRow({
    super.key,
    required this.item,
    this.onTap,
    this.boxed = true,
    this.compact = false,
    this.timeOnly = false,
  });

  static final _day = DateFormat('d MMM');
  static final _time = DateFormat('HH:mm');

  final ActivityItem item;
  final VoidCallback? onTap;
  final bool boxed;
  final bool compact;
  final bool timeOnly;

  String get _when {
    final at = item.at.toLocal();
    final now = DateTime.now();
    final today = at.year == now.year && at.month == now.month && at.day == now.day;
    return today || timeOnly ? _time.format(at) : _day.format(at);
  }

  String get _subtitle => [
    if (item.kind == ActivityKind.payout) ?item.institution,
    if (item.kind == ActivityKind.payout) ?item.last4,
    _when,
  ].join(' · ');

  Color get _statusColor => switch (ActivityWords.status(item.status)) {
    'Done' => AppColors.confirmed,
    'Stopped' => AppColors.warning,
    "Didn't go through" => AppColors.danger,
    _ => AppColors.textSecondary,
  };

  @override
  Widget build(BuildContext context) {
    final lines = compact ? 1 : 2;
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: boxed ? BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)) : null,
        child: Row(
          children: [
            ActivityBadge(item: item),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ActivityWords.title(item),
                    maxLines: lines,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(_subtitle, maxLines: lines, overflow: TextOverflow.ellipsis, style: AppType.detail),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  ActivityWords.amount(item),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppType.tabular,
                    color: item.isStopped ? AppColors.textTertiary : AppColors.textPrimary,
                    decoration: item.isStopped ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ActivityWords.status(item.status),
                  style: TextStyle(fontSize: 13, color: _statusColor, fontFeatures: AppType.tabular),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityBadge extends StatelessWidget {
  const ActivityBadge({super.key, required this.item, this.size = 44});

  final ActivityItem item;
  final double size;

  @override
  Widget build(BuildContext context) => switch (item.kind) {
    ActivityKind.deposit => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
      child: Icon(Icons.arrow_downward_rounded, size: size * 0.4, color: AppColors.confirmed),
    ),
    ActivityKind.payout => SizedBox.square(
      dimension: size,
      child: Center(
        child: InstitutionLogo(
          name: item.institution ?? item.partyName,
          logoKey: item.institution?.toLowerCase().replaceAll(' ', '-'),
          size: size * 0.82,
        ),
      ),
    ),
    _ => SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PersonAvatar(name: item.partyName, photoUrl: item.photoUrl, size: size),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: size * 0.4,
              height: size * 0.4,
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
              child: Icon(
                item.isIncoming ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                size: size * 0.22,
                color: item.isIncoming ? AppColors.confirmed : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    ),
  };
}
