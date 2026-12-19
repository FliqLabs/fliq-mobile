import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/deposit_address.dart';
import '../../domain/entities/deposit_status.dart';
import '../cubit/receive_cubit.dart';
import 'chain_logo.dart';

/// What happens after the transfer is seen: on its chain, moving to the balance, in the balance. A deposit that is not
/// coming stops where it was seen, with nothing turning.
class ArrivingView extends StatefulWidget {
  const ArrivingView({super.key, required this.state, required this.onDone, required this.onNewAddress});

  static const notReceived = 'Not received';
  static const belowMinimum = 'The amount was below the minimum.';
  static const contactUs = "Contact us and we'll sort it out.";

  final ReceiveState state;
  final VoidCallback onDone;
  final VoidCallback onNewAddress;

  static String title(DepositStage stage) => stage.isNotComing ? notReceived : 'Arriving';

  static String caption(ReceiveState state, {required int secondsLeft}) {
    final stage = state.stage;
    if (stage == DepositStage.landed) return 'in your balance';
    if (stage == DepositStage.underpaid) return '$belowMinimum $contactUs';
    if (stage.isNotComing) return contactUs;
    if (stage == DepositStage.waiting) return "We'll show it here the moment it arrives";
    if (stage == DepositStage.seen || stage == DepositStage.bridging) return 'Received. Arriving in your balance';
    if (secondsLeft >= 120) return 'about ${secondsLeft ~/ 60} minutes left';
    return secondsLeft == 1 ? 'about a second left' : 'about $secondsLeft seconds left';
  }

  @override
  State<ArrivingView> createState() => _ArrivingViewState();
}

class _ArrivingViewState extends State<ArrivingView> {
  static final _time = DateFormat.jms();

  final _sentAt = DateTime.now();
  Timer? _clock;
  var _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  DepositStage get _stage => widget.state.stage;

  /// How far the timeline got. A deposit that is not coming stops where it was seen.
  DepositStage get _reached {
    if (!_stage.isNotComing) return _stage;
    return widget.state.status?.seenAt == null ? DepositStage.waiting : DepositStage.seen;
  }

  double _progress(DepositAddress deposit) {
    if (_stage.isNotComing) return 0;
    if (_stage == DepositStage.landed) return 1;
    final elapsed = _now.difference(_sentAt).inMilliseconds / 1000;
    return (elapsed / (deposit.etaSeconds < 1 ? 1 : deposit.etaSeconds)).clamp(0.04, 0.95);
  }

  int _secondsLeft(DepositAddress deposit) {
    final left = deposit.etaSeconds - _now.difference(_sentAt).inSeconds;
    return left < 1 ? 1 : left;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final deposit = state.deposit;
    if (deposit == null) return const SizedBox.shrink();
    final source = deposit.source;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                const SizedBox(height: 28),
                Center(
                  child: SizedBox.square(
                    dimension: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: _progress(deposit)),
                            duration: const Duration(seconds: 1),
                            builder: (_, value, _) => CircularProgressIndicator(
                              value: value,
                              strokeWidth: 2,
                              strokeCap: StrokeCap.round,
                              backgroundColor: context.colors.rowDivider,
                              color: _stage == DepositStage.landed
                                  ? context.colors.confirmed
                                  : context.colors.textPrimary,
                            ),
                          ),
                        ),
                        ChainLogo(source: source, size: 34),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(child: _amount(state)),
                const SizedBox(height: 8),
                Text(
                  ArrivingView.caption(state, secondsLeft: _secondsLeft(deposit)),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: _stage == DepositStage.landed ? context.colors.confirmed : context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                Glass(
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                  child: Column(
                    children: [
                      _step(
                        'Seen on ${source.chain}',
                        detail: _seenDetail(state),
                        logo: ChainLogo(source: source, size: 28),
                        reached: DepositStage.seen,
                      ),
                      _step(
                        'Moving to your balance',
                        detail: _bridgeDetail(state),
                        logo: const _MarkLogo(icon: 'arrow.left.arrow.right'),
                        reached: DepositStage.bridging,
                      ),
                      _step(
                        'In your balance',
                        detail: _balanceDetail(state),
                        logo: const _MarkLogo(icon: 'wallet.bifold'),
                        reached: DepositStage.landed,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (state.addressClosed) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'This address is used up. For another deposit, get a new address.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
              ),
            ),
            PrimaryButton(
              label: 'Get a new address',
              filled: false,
              onPressed: state.isReserving ? null : widget.onNewAddress,
            ),
            const SizedBox(height: 8),
          ],
          PrimaryButton(label: 'Back to home', onPressed: widget.onDone),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _amount(ReceiveState state) {
    const light = TextStyle(fontSize: 30, fontWeight: FontWeight.w300, letterSpacing: -0.6);
    if (_stage.isNotComing) return const Text(ArrivingView.notReceived, style: light);
    final landing = state.landing;
    if (landing != null) return HeroAmount(symbol: '+\$', value: Money.amount(landing));
    return Text('Waiting for your ${state.source.token}', style: light, textAlign: TextAlign.center);
  }

  String _seenDetail(ReceiveState state) {
    final seen = state.status?.seenAt;
    final received = state.status?.received;
    if (seen == null || received == null) return 'waiting';
    return '${_time.format(seen.toLocal())} · ${Money.amount(received)} ${state.source.token}';
  }

  String _bridgeDetail(ReceiveState state) {
    final at = state.status?.bridgingAt;
    if (at == null) return 'Converting to dollars';
    final fee = state.deposit?.fee;
    return fee == null ? _time.format(at.toLocal()) : '${_time.format(at.toLocal())} · fee ${Money.dollars(fee)}';
  }

  String _balanceDetail(ReceiveState state) {
    if (_stage == DepositStage.landed) return "it's in your balance";
    if (_stage.isNotComing) return 'not received';
    final landing = state.landing;
    if (landing == null) return 'your balance updates when it lands';
    return '${Money.dollars(landing)} lands in your balance';
  }

  Widget _step(
    String title, {
    required String detail,
    required Widget logo,
    required DepositStage reached,
    bool isLast = false,
  }) {
    final done = _reached.index >= reached.index;
    final active = !done && !_stage.isNotComing && _stage.index + 1 == reached.index;
    final lit = done || active;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                _StepIcon(logo: logo, phase: done ? _Phase.done : (active ? _Phase.active : _Phase.pending)),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      constraints: const BoxConstraints(minHeight: 22),
                      color: done ? context.colors.textPrimary : context.colors.strokeDisabled,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 6, bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: lit ? context.colors.textPrimary : context.colors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 13,
                      color: lit ? context.colors.textSecondary : context.colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Phase { done, active, pending }

/// A step's logo: ticked when done, circled by a turning ring while it runs, faded until then.
class _StepIcon extends StatelessWidget {
  const _StepIcon({required this.logo, required this.phase});

  final Widget logo;
  final _Phase phase;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 34,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (phase == _Phase.active)
          SizedBox.square(
            dimension: 34,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.colors.textPrimary,
              backgroundColor: context.colors.hairline,
            ),
          ),
        if (phase == _Phase.pending)
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.textTertiary, width: 1.5),
            ),
          ),
        Opacity(opacity: phase == _Phase.pending ? 0.4 : 1, child: logo),
        if (phase == _Phase.done)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                color: context.colors.confirmed,
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.surface, width: 2),
              ),
              child: const FliqIcon('checkmark', size: 8, color: Colors.white),
            ),
          ),
      ],
    ),
  );
}

class _MarkLogo extends StatelessWidget {
  const _MarkLogo({required this.icon});

  final String icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    decoration: BoxDecoration(color: context.colors.markFill, shape: BoxShape.circle),
    child: FliqIcon(icon, size: 16, color: context.colors.textPrimary),
  );
}
