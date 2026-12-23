import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/home_rate.dart';
import '../cubit/home_cubit.dart';

class BalanceView extends StatefulWidget {
  const BalanceView({super.key, required this.state, required this.onToggleHidden, this.dwell = walk});

  static const hidden = '••••';

  /// Every three seconds the next corridor, so Home shows Kenya and Ghana as well as Nigeria.
  static const walk = Duration(seconds: 3);

  final HomeState state;
  final VoidCallback onToggleHidden;
  final Duration dwell;

  @override
  State<BalanceView> createState() => _BalanceViewState();
}

class _BalanceViewState extends State<BalanceView> {
  Timer? _walk;
  var _pillIndex = 0;

  @override
  void initState() {
    super.initState();
    _keepWalking();
  }

  @override
  void didUpdateWidget(BalanceView old) {
    super.didUpdateWidget(old);
    _keepWalking();
  }

  /// The pill walks only when there is more than one corridor to show.
  void _keepWalking() {
    final many = widget.state.pillRates.length > 1;
    if (many && _walk == null) {
      _walk = Timer.periodic(widget.dwell, (_) => setState(() => _pillIndex++));
    } else if (!many && _walk != null) {
      _walk?.cancel();
      _walk = null;
    }
  }

  @override
  void dispose() {
    _walk?.cancel();
    super.dispose();
  }

  /// The corridor the pill quotes now.
  HomeRate? get _pillRate {
    final rates = widget.state.pillRates;
    return rates.isEmpty ? null : rates[_pillIndex % rates.length];
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final balance = state.balance;
    final rate = _pillRate;
    final amount = balance == null ? '0.00' : Money.dollars(balance.usd).substring(1);
    return Column(
      children: [
        Pressable(
          onTap: widget.onToggleHidden,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Balance', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
                const SizedBox(width: 8),
                FliqIcon(state.hidesBalance ? 'eye.slash' : 'eye', size: 16, color: context.colors.textSecondary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '\$',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w300, color: context.colors.textSecondary),
              ),
              const SizedBox(width: 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    state.hidesBalance ? BalanceView.hidden : amount,
                    maxLines: 1,
                    style: AppType.hero(context)
                        .copyWith(color: balance == null ? context.colors.textDisabled : context.colors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (rate == null)
          Container(
            width: 200,
            height: 36,
            decoration: ShapeDecoration(color: context.colors.surface, shape: const StadiumBorder()),
          )
        else
          Glass(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Only the words change; the capsule stays put and eases to the new width.
            child: AnimatedSize(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (current, previous) =>
                    Stack(alignment: Alignment.center, children: [...previous, ?current]),
                child: Text.rich(
                  key: ValueKey(rate.currency),
                  TextSpan(
                    style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
                    children: [
                      if (balance != null && balance.hasMoneyOnTheWay && !state.hidesBalance) ...[
                        TextSpan(text: Money.dollars(balance.onTheWayUsd), style: _value(context)),
                        const TextSpan(text: ' on the way · '),
                      ],
                      const TextSpan(text: '\$1 = '),
                      TextSpan(text: Money.rate(rate.perDollar, rate.symbol), style: _value(context)),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }

  static TextStyle _value(BuildContext context) =>
      TextStyle(fontWeight: FontWeight.w500, color: context.colors.textPrimary);
}
