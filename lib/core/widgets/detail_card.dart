import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_type.dart';

class DetailCard extends StatelessWidget {
  const DetailCard({super.key, required this.rows});

  final List<DetailRow> rows;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: ColoredBox(
      color: context.colors.surface,
      child: Column(
        children: [
          for (final (index, row) in rows.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: index == rows.length - 1 ? null : Border(bottom: BorderSide(color: context.colors.rowDivider)),
              ),
              child: row,
            ),
        ],
      ),
    ),
  );
}

class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    child: Row(
      children: [
        Text(label, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: valueColor ?? context.colors.textPrimary,
              fontFeatures: AppType.tabular,
            ),
          ),
        ),
      ],
    ),
  );
}
