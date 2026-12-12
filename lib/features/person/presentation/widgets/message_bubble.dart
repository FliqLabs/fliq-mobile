import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../domain/entities/conversation.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.item, this.showsCaption = true});

  static final _time = DateFormat('HH:mm');

  final ActivityItem item;
  final bool showsCaption;

  @override
  Widget build(BuildContext context) {
    final mine = !item.isIncoming;
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    return Padding(
      padding: EdgeInsets.only(bottom: showsCaption ? 10 : 4),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: item.isStopped ? 0.55 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: mine ? Colors.white : AppColors.glassFill,
                border: mine ? null : Border.all(color: AppColors.glassStroke),
                borderRadius: BorderRadius.only(
                  topLeft: big,
                  topRight: big,
                  bottomLeft: mine ? big : small,
                  bottomRight: mine ? small : big,
                ),
              ),
              child: Text(
                Money.dollars((item.usd ?? '0').replaceFirst('-', '')),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppType.tabular,
                  color: mine ? Colors.black : AppColors.textPrimary,
                  decoration: item.isStopped ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
          if (showsCaption)
            Padding(
              padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
              child: Text(
                item.isStopped
                    ? '${Conversation.status(item)} · nothing moved'
                    : '${Conversation.status(item)} · ${_time.format(item.at.toLocal())}',
                style: TextStyle(fontSize: 11, color: item.isStopped ? AppColors.warning : AppColors.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

class DayLabel extends StatelessWidget {
  const DayLabel({super.key, required this.day});

  static final _format = DateFormat('EEE d MMM');

  final DateTime day;

  static String title(DateTime day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(day.year, day.month, day.day);
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return _format.format(day);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Center(
      child: Text(
        title(day.toLocal(), DateTime.now()),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textTertiary),
      ),
    ),
  );
}
