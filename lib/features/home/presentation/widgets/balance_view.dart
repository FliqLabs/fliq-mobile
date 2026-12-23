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
  const BalanceView({super.key, required this.state, required this.onToggleHidden, this.onShow, this.dwell = walk});

  static const hidden = '••••';

  /// Every three seconds the next corridor, so Home shows Kenya and Ghana as well as Nigeria.
  static const walk = Duration(seconds: 3);

  final HomeState state;
  final VoidCallback onToggleHidden;

  /// Picks the currency the balance is shown in. The iPhone's "Show balance in" menu.
  final ValueChanged<DisplayCurrency>? onShow;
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

  /// The pill walks only while dollars are shown and there is more than one corridor to show.
  void _keepWalking() {
    final many = widget.state.localRate == null && widget.state.pillRates.length > 1;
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

  /// The corridor the pill quotes now: the currency on screen, or each corridor in turn while dollars are shown.
  HomeRate? get _pillRate {
    if (widget.state.localRate case final local?) return local;
    final rates = widget.state.pillRates;
    return rates.isEmpty ? null : rates[_pillIndex % rates.length];
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final balance = state.balance;
    final rate = _pillRate;
    final local = state.localBalance;
    final symbol = local == null ? r'$' : state.shown.symbol;
    final amount = local != null
        ? Money.grouped(local)
        : balance == null
        ? '0.00'
        : Money.dollars(balance.usd).substring(1);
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
        Semantics(
          button: true,
          label: state.hidesBalance ? 'Balance hidden' : '$symbol$amount',
          hint: 'Change the currency',
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onShow == null ? null : () => _pick(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      symbol,
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w300, color: context.colors.textSecondary),
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            text: state.hidesBalance ? BalanceView.hidden : amount,
                            children: [
                              // The chevron sits on the figures' baseline, as the iPhone's firstTextBaseline does.
                              WidgetSpan(
                                alignment: PlaceholderAlignment.baseline,
                                baseline: TextBaseline.alphabetic,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: FliqIcon('chevron.down', size: 14, color: context.colors.textTertiary),
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          style: AppType.hero(
                            context,
                          ).copyWith(color: balance == null ? context.colors.textDisabled : context.colors.textPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                      if (balance != null && state.localRate != null && !state.hidesBalance) ...[
                        TextSpan(text: Money.dollars(balance.usd), style: _value(context)),
                        const TextSpan(text: ' · '),
                      ] else if (balance != null && balance.hasMoneyOnTheWay && !state.hidesBalance) ...[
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

  /// "Show balance in": dollars, or a local currency at the live payout rate.
  Future<void> _pick(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final center = box.localToGlobal(box.size.center(Offset.zero), ancestor: overlay);
    final c = context.colors;
    final picked = await showMenu<DisplayCurrency>(
      context: context,
      color: c.surfaceRaised,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      position: RelativeRect.fromLTRB(center.dx - 120, center.dy + 40, center.dx - 120, 0),
      items: [
        for (final currency in DisplayCurrency.values)
          PopupMenuItem(
            value: currency,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: currency == widget.state.shown ? FliqIcon('checkmark', size: 16, color: c.textPrimary) : null,
                ),
                Flexible(
                  child: Text(
                    '${currency.title} (${currency.symbol})',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, color: c.textPrimary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    if (picked != null) widget.onShow?.call(picked);
  }

  static TextStyle _value(BuildContext context) =>
      TextStyle(fontWeight: FontWeight.w500, color: context.colors.textPrimary);
}
