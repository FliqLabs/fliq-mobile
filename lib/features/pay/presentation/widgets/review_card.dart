import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/format/names.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../domain/entities/dollar_send.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.draft});

  final DollarSendDraft draft;

  static (String, String) receives(DollarSendDraft draft) => switch (draft.receiveCurrency) {
    'NGN' => ('₦', Money.naira(double.tryParse(draft.receiveAmount) ?? 0).substring(1)),
    'USD' => ('\$', Money.dollars(draft.receiveAmount).substring(1)),
    final other => (other, draft.receiveAmount),
  };

  @override
  Widget build(BuildContext context) => DetailCard(
    rows: [
      DetailRow(label: 'To', value: Names.titleCase(draft.toName)),
      DetailRow(label: 'You send', value: Money.dollars(draft.usd)),
      DetailRow(label: 'Fee', value: Money.dollars(draft.feeUsd)),
    ],
  );
}
