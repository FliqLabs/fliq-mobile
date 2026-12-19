import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/pressable.dart';

class CopyRow extends StatefulWidget {
  const CopyRow({super.key, required this.label, required this.value, this.copy});

  final String label;
  final String value;
  final String? copy;

  @override
  State<CopyRow> createState() => _CopyRowState();
}

class _CopyRowState extends State<CopyRow> {
  var _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  void _copy() {
    unawaited(Clipboard.setData(ClipboardData(text: widget.copy ?? widget.value)));
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 18, right: 8, top: 8, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.label, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
              const SizedBox(height: 4),
              Text(
                widget.value,
                style: TextStyle(fontSize: 17, color: context.colors.textPrimary, fontFeatures: AppType.tabular),
              ),
            ],
          ),
        ),
        Pressable(
          onTap: _copy,
          child: SizedBox.square(
            dimension: 44,
            child: FliqIcon(
              _copied ? 'checkmark' : 'doc.on.doc',
              size: 20,
              color: _copied ? context.colors.confirmed : context.colors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    child: Row(
      children: [
        Text(label, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const Spacer(),
        Text(
          value,
          style: TextStyle(fontSize: 15, color: context.colors.textPrimary, fontFeatures: AppType.tabular),
        ),
      ],
    ),
  );
}
