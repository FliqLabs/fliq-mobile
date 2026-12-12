import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../domain/entities/conversation.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.item});

  static final _when = DateFormat('d MMM, HH:mm');

  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final mine = !item.isIncoming;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 240),
        decoration: BoxDecoration(
          color: mine ? Colors.white : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              Money.dollars((item.usd ?? '0').replaceFirst('-', '')),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: mine ? Colors.black : AppColors.textPrimary,
                decoration: item.isStopped ? TextDecoration.lineThrough : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${Conversation.status(item)} · ${_when.format(item.at.toLocal())}',
              style: TextStyle(fontSize: 12, color: mine ? Colors.black54 : AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
