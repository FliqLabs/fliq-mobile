import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class PayByCountdown extends StatefulWidget {
  const PayByCountdown({super.key, required this.payBy});

  final DateTime payBy;

  @override
  State<PayByCountdown> createState() => _PayByCountdownState();
}

class _PayByCountdownState extends State<PayByCountdown> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.payBy.difference(DateTime.now());
    final text = left.isNegative
        ? 'This account has expired.'
        : 'Pay within ${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}';
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 14, color: left.isNegative ? context.colors.warning : context.colors.textSecondary),
    );
  }
}
