import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/dollar_send.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.draft});

  final DollarSendDraft draft;

  String get _receives => switch (draft.receiveCurrency) {
    'NGN' => Money.naira(double.tryParse(draft.receiveAmount) ?? 0),
    'USD' => Money.dollars(draft.receiveAmount),
    final other => '${draft.receiveAmount} $other',
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
    child: Column(
      children: [
        _line('To', draft.toName),
        _line('You send', Money.dollars(draft.usd)),
        _line('Fee', Money.dollars(draft.feeUsd)),
        _line('They get', _receives, isLast: true),
      ],
    ),
  );

  Widget _line(String label, String value, {bool isLast = false}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: isLast ? null : const Border(bottom: BorderSide(color: Color(0x0FFFFFFF))),
    ),
    child: Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
