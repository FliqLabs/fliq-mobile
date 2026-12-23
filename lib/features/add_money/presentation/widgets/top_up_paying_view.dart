import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/bank_top_up.dart';

/// The account to pay, as the iPhone's TopUpPayingView: each value copyable where it is shown, a live countdown, and
/// where the money is.
class TopUpPayingView extends StatefulWidget {
  const TopUpPayingView({
    super.key,
    required this.topUp,
    required this.onDone,
    this.requested,
    this.payerName,
    this.now,
  });

  final BankTopUp topUp;

  /// The naira the person chose. Paycrest adds its fee, so the amount to send is a little higher.
  final int? requested;

  /// The verified name. Paycrest returns money paid from an account in any other name.
  final String? payerName;
  final VoidCallback onDone;

  /// For tests: the clock.
  final DateTime Function()? now;

  static final _grouped = NumberFormat('#,##0', 'en_US');
  static final _groupedKobo = NumberFormat('#,##0.00', 'en_US');

  /// ₦10,030.14, or ₦10,030 when there are no kobo.
  static String nairaText(double value) {
    final hasKobo = (value * 100).round() % 100 != 0;
    return '₦${hasKobo ? _groupedKobo.format(value) : _grouped.format(value.round())}';
  }

  /// What banks accept in the amount field: digits and a point, no symbol or commas.
  static String plain(String naira) {
    final value = double.tryParse(naira) ?? 0;
    final cents = (value * 100).round();
    if (cents % 100 == 0) return '${cents ~/ 100}';
    final fraction = (cents % 100).toString().padLeft(2, '0');
    return '${cents ~/ 100}.${fraction.endsWith('0') ? fraction.substring(0, 1) : fraction}';
  }

  /// 0123 456 789 reads back easier than ten digits in a row.
  static String grouped(String number) =>
      number.length == 10 ? '${number.substring(0, 4)} ${number.substring(4, 7)} ${number.substring(7)}' : number;

  @override
  State<TopUpPayingView> createState() => _TopUpPayingViewState();
}

class _TopUpPayingViewState extends State<TopUpPayingView> {
  String? _copied;
  var _sent = false;
  late DateTime _now = _clock();
  Timer? _tick;
  Timer? _uncopy;

  DateTime _clock() => widget.now?.call() ?? DateTime.now();

  BankTopUp get _topUp => widget.topUp;

  /// Paycrest's exact figure, kobo included: a transfer short by even 14 kobo is sent back.
  double get _exact => double.tryParse(_topUp.naira) ?? 0;

  bool get _received => _topUp.state == TopUpState.paidIn;

  /// Paycrest stops watching the account at payBy: the number is never shown or copied after that.
  bool get _closed => !_received && !_now.isBefore(_topUp.payBy);

  @override
  void initState() {
    super.initState();
    // Moves every second, so the account leaves the screen the moment its time is up.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = _clock());
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _uncopy?.cancel();
    super.dispose();
  }

  void _copy(String value, String key) {
    unawaited(Clipboard.setData(ClipboardData(text: value)));
    unawaited(HapticFeedback.lightImpact());
    setState(() => _copied = key);
    _uncopy?.cancel();
    _uncopy = Timer(const Duration(milliseconds: 1600), () {
      if (mounted && _copied == key) setState(() => _copied = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: 12, bottom: 16),
            children: [
              _header(context),
              const SizedBox(height: 16),
              if (_closed)
                _closedCard(context)
              else ...[
                if (!_received) ...[_payFromCard(context), const SizedBox(height: 16)],
                _accountCard(context),
                const SizedBox(height: 16),
                _TopUpProgress(received: _received, sent: _sent),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (_closed)
          PrimaryButton(label: 'Start again', onPressed: widget.onDone)
        else if (_received || !_sent)
          PrimaryButton(
            label: _received ? 'Done' : "I've sent it",
            onPressed: _received ? widget.onDone : () => setState(() => _sent = true),
          )
        else ...[
          Text(
            'You can leave this screen. Your balance updates the moment it lands.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.textTertiary),
          ),
          const SizedBox(height: 10),
          PrimaryButton(label: 'Back to Home', onPressed: widget.onDone),
        ],
      ],
    );
  }

  Widget _header(BuildContext context) {
    final c = context.colors;
    final requested = widget.requested;
    final open = !_received && !_closed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _received
              ? 'Payment received'
              : _closed
              ? 'Time ran out for'
              : _sent
              ? 'Watching for your transfer of'
              : 'Send exactly',
          style: TextStyle(fontSize: 15, color: c.textSecondary),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  TopUpPayingView.nairaText(_exact),
                  maxLines: 1,
                  style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w700, fontFeatures: AppType.tabular),
                ),
              ),
            ),
            const SizedBox(width: 12),
            if (open)
              _CopyButton(
                done: _copied == 'amount',
                what: 'amount',
                onTap: () => _copy(TopUpPayingView.plain(_topUp.naira), 'amount'),
              ),
          ],
        ),
        if (requested != null && _exact > requested) ...[
          const SizedBox(height: 10),
          Text(
            '${Money.naira(requested.toDouble())} + ${TopUpPayingView.nairaText(_exact - requested)} Paycrest fee',
            style: TextStyle(fontSize: 13, color: c.textSecondary),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: ShapeDecoration(color: c.confirmed.withValues(alpha: 0.18), shape: const StadiumBorder()),
              child: Text(
                'You get ${Money.dollars(_topUp.usd)}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.confirmed),
              ),
            ),
            if (open) ...[const SizedBox(width: 8), _Countdown(until: _topUp.payBy, now: _now)],
          ],
        ),
      ],
    );
  }

  Widget _closedCard(BuildContext context) => Glass(
    radius: 24,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('This account has closed', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
          "Don't send money to it. Start again for a new account. If you already sent money, keep your bank receipt "
          'and contact support.',
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
      ],
    ),
  );

  /// Said before the account number, so nobody pays from someone else's account and waits for a refund.
  Widget _payFromCard(BuildContext context) {
    final c = context.colors;
    final name = widget.payerName;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FliqIcon('person.crop.circle', size: 24, color: c.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pay from an account in your name',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                if (name != null && name.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'monospace',
                      color: c.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Any of your banks works. Money from an account in another name goes back to it, and nothing is added.',
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountCard(BuildContext context) {
    final c = context.colors;
    final bank = _topUp.bankName;
    return Glass(
      radius: 24,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.wash(0.1), shape: BoxShape.circle),
                  child: Text(
                    bank.isEmpty ? '' : bank.substring(0, 1),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bank, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        _topUp.accountName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: c.wash(0.08)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Account number', style: TextStyle(fontSize: 13, color: c.textSecondary)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          TopUpPayingView.grouped(_topUp.accountNumber),
                          maxLines: 1,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, fontFamily: 'monospace'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _CopyButton(
                  done: _copied == 'account',
                  what: 'account number',
                  onTap: () => _copy(_topUp.accountNumber, 'account'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({required this.done, required this.what, required this.onTap});

  final bool done;
  final String what;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = done ? c.confirmed : c.textPrimary;
    return Semantics(
      button: true,
      label: done ? 'Copied' : 'Copy $what',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Glass(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FliqIcon(done ? 'checkmark' : 'doc.on.doc', size: 15, color: color),
              const SizedBox(width: 6),
              Text(
                done ? 'Copied' : 'Copy',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minutes and seconds left to pay, amber in the last five minutes.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.until, required this.now});

  final DateTime until;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final left = until.difference(now).inSeconds.clamp(0, 1 << 30);
    final color = left < 300 ? c.warning : c.textSecondary;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: ShapeDecoration(color: c.wash(0.08), shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FliqIcon('clock', size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            left > 0 ? 'Pay within ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}' : 'Time is up',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color, fontFeatures: AppType.tabular),
          ),
        ],
      ),
    );
  }
}

enum _StepState { waiting, active, done }

/// Where the money is: your transfer, the naira arriving, then the dollars in your balance.
class _TopUpProgress extends StatefulWidget {
  const _TopUpProgress({required this.received, required this.sent});

  final bool received;
  final bool sent;

  @override
  State<_TopUpProgress> createState() => _TopUpProgressState();
}

class _TopUpProgressState extends State<_TopUpProgress> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final received = widget.received;
    final sent = widget.sent;
    return Glass(
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _step(
            context,
            sent ? 'Looking for your transfer' : 'Waiting for your transfer',
            sent ? 'Banks usually take under a minute' : 'Send it from your bank app',
            received ? _StepState.done : _StepState.active,
          ),
          _line(context, done: received),
          _step(
            context,
            'Naira received',
            'Turning it into dollars',
            received ? _StepState.active : _StepState.waiting,
          ),
          _line(context, done: false),
          _step(context, 'Dollars in your balance', 'Seconds after that', _StepState.waiting),
        ],
      ),
    );
  }

  Widget _step(BuildContext context, String title, String detail, _StepState state) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox.square(
          dimension: 22,
          child: Center(
            child: switch (state) {
              _StepState.done => FliqIcon('checkmark.circle.fill', size: 20, color: c.confirmed),
              _StepState.active => AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: 1 - _pulse.value,
                      child: Container(
                        width: 10 + 12 * _pulse.value,
                        height: 10 + 12 * _pulse.value,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: c.warning.withValues(alpha: 0.5)),
                      ),
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: c.warning),
                    ),
                  ],
                ),
              ),
              _StepState.waiting => Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.wash(0.25), width: 1.5),
                ),
              ),
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: state == _StepState.active ? FontWeight.w600 : FontWeight.w400,
                  color: state == _StepState.waiting ? c.textTertiary : c.textPrimary,
                ),
              ),
              if (state == _StepState.active) ...[
                const SizedBox(height: 2),
                Text(detail, style: TextStyle(fontSize: 12, color: c.textSecondary)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _line(BuildContext context, {required bool done}) => Container(
    width: 2,
    height: 18,
    margin: const EdgeInsets.only(left: 10),
    color: done ? context.colors.confirmed : context.colors.wash(0.12),
  );
}
