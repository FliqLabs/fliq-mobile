import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/format/names.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../domain/entities/dollar_send.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.draft, this.covers});

  final DollarSendDraft draft;

  /// For a fliq Plus payment: what the money buys, where a send names who gets it.
  final String? covers;

  static (String, String) receives(DollarSendDraft draft) => switch (draft.receiveCurrency) {
    'NGN' => ('₦', Money.naira(double.tryParse(draft.receiveAmount) ?? 0).substring(1)),
    'USD' => ('\$', Money.dollars(draft.receiveAmount).substring(1)),
    final other => (other, draft.receiveAmount),
  };

  /// "Free" while fliq pays the network fee, "$0.20" once the covered sends are used up.
  static String fee(DollarSendDraft draft) => Money.cents(draft.feeUsd) > 0 ? Money.dollars(draft.feeUsd) : 'Free';

  @override
  Widget build(BuildContext context) => DetailCard(
    rows: [
      if (covers case final covers?)
        DetailRow(label: 'Covers', value: covers)
      else
        DetailRow(label: 'To', value: Names.titleCase(draft.toName)),
      DetailRow(label: 'You send', value: Money.dollars(draft.usd)),
      DetailRow(label: 'Fee', value: fee(draft)),
    ],
  );
}
