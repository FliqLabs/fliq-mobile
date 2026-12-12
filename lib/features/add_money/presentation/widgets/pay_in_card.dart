import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/bank_top_up.dart';

class PayInCard extends StatelessWidget {
  const PayInCard({super.key, required this.topUp});

  final BankTopUp topUp;

  @override
  Widget build(BuildContext context) {
    final naira = Money.naira(double.tryParse(topUp.naira) ?? 0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          _Line(label: 'Amount', value: naira, copy: topUp.naira),
          _Line(label: 'Account number', value: topUp.accountNumber, copy: topUp.accountNumber),
          _Line(label: 'Bank', value: topUp.bankName),
          _Line(label: 'Account name', value: topUp.accountName),
          _Line(label: 'You get', value: Money.dollars(topUp.usd)),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.copy});

  final String label;
  final String value;
  final String? copy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          if (copy case final text?)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.textSecondary),
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: text)));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text('$label copied')));
              },
            ),
        ],
      ),
    );
  }
}
