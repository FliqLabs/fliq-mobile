import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/pressable.dart';

/// What an amount would grow to at today's rate: an amount to step through, a period, the projected balance and a bar
/// for each month on the way. It is arithmetic on the rate shown, nothing is promised. Matches the iPhone's.
class EarnSimulator extends StatefulWidget {
  const EarnSimulator({super.key, required this.apy, this.now});

  /// The yearly rate as a fraction: 0.0838 is 8.38%.
  final double apy;
  final DateTime? now;

  static const amounts = <double>[50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000];

  /// Compound growth at the yearly rate for a number of months.
  static double grow(double amount, double apy, int months) => amount * math.pow(1 + apy, months / 12);

  /// The balance at each step along the way: four weekly points inside a month, otherwise one a month, up to 12.
  static List<double> path(double amount, double apy, int months) {
    if (months <= 1) return [for (var week = 1; week <= 4; week++) amount * math.pow(1 + apy, week / 52)];
    final count = math.min(12, months);
    return [for (var step = 1; step <= count; step++) grow(amount, apy, months * step ~/ count)];
  }

  /// "$1,234.56".
  static String dollars(double value) => '\$${NumberFormat('#,##0.00', 'en_US').format(value)}';

  @override
  State<EarnSimulator> createState() => _EarnSimulatorState();
}

enum EarnPeriod {
  month(1, '1m'),
  quarter(3, '3m'),
  year(12, '1y'),
  twoYears(24, '2y');

  const EarnPeriod(this.months, this.label);

  final int months;
  final String label;
}

class _EarnSimulatorState extends State<EarnSimulator> {
  var _step = 2;
  var _period = EarnPeriod.year;

  double get _amount => EarnSimulator.amounts[_step];
  double get _projected => EarnSimulator.grow(_amount, widget.apy, _period.months);

  String get _endLabel {
    final now = widget.now ?? DateTime.now();
    final end = DateTime(now.year, now.month + _period.months, now.day);
    return DateFormat('MMM y', 'en_US').format(end);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = still ? Duration.zero : const Duration(milliseconds: 300);
    return Semantics(
      container: true,
      child: Container(
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Simulate earnings',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                    ),
                  ),
                  _stepper(c),
                ],
              ),
            ),
            Container(height: 0.5, color: c.hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your projected balance', style: TextStyle(fontSize: 14, color: c.textSecondary)),
                  const SizedBox(height: 4),
                  _Rolling(
                    value: _projected,
                    duration: duration,
                    builder: (value) => Text(
                      EarnSimulator.dollars(value),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.8,
                        color: c.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _Rolling(
                    value: _projected - _amount,
                    duration: duration,
                    builder: (gain) => Text(
                      '+${EarnSimulator.dollars(gain)} by $_endLabel',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: c.confirmed,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
              child: SizedBox(height: 96, child: _bars(c, duration)),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 16), child: _periods(c)),
          ],
        ),
      ),
    );
  }

  Widget _stepper(FliqColors c) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _round(c, 'minus', 'Less', enabled: _step > 0, onTap: () => setState(() => _step--)),
      const SizedBox(width: 10),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 72),
        child: Text(
          '\$${Money.grouped(_amount.round())}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      const SizedBox(width: 10),
      _round(
        c,
        'plus',
        'More',
        enabled: _step < EarnSimulator.amounts.length - 1,
        onTap: () => setState(() => _step++),
      ),
    ],
  );

  Widget _round(FliqColors c, String icon, String label, {required bool enabled, required VoidCallback onTap}) =>
      Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: Pressable(
          scale: 0.9,
          onTap: enabled ? onTap : null,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
            child: Center(child: FliqIcon(icon, size: 14, color: enabled ? c.textPrimary : c.textDisabled)),
          ),
        ),
      );

  Widget _periods(FliqColors c) => Row(
    children: [
      for (final (index, option) in EarnPeriod.values.indexed) ...[
        if (index > 0) const SizedBox(width: 6),
        Expanded(
          child: Pressable(
            scale: 0.96,
            onTap: () => setState(() => _period = option),
            child: Container(
              height: 32,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: option == _period ? c.inverse : c.surfaceRaised,
                shape: const StadiumBorder(),
              ),
              child: Text(
                option.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: option == _period ? c.onInverse : c.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  /// One bar per month, or per week inside a month, rising from the amount put in to the projected balance.
  Widget _bars(FliqColors c, Duration duration) {
    final points = EarnSimulator.path(_amount, widget.apy, _period.months);
    final gain = math.max(points.last - _amount, 0.000001);
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (index, value) in points.indexed) ...[
            if (index > 0) const SizedBox(width: 4),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: 0.18 + 0.82 * (value - _amount) / gain),
                duration: duration,
                curve: Curves.easeOutCubic,
                builder: (context, height, _) => Container(
                  height: math.max(6, 96 * height),
                  decoration: BoxDecoration(
                    color: index == points.length - 1
                        ? c.confirmed
                        : c.confirmed.withValues(alpha: 0.35 + 0.45 * height),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A number that rolls to its new value instead of jumping, like the iPhone's numeric text transition.
class _Rolling extends StatelessWidget {
  const _Rolling({required this.value, required this.duration, required this.builder});

  final double value;
  final Duration duration;
  final Widget Function(double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value),
    duration: duration,
    curve: Curves.easeOutCubic,
    builder: (context, shown, _) => builder(shown),
  );
}
