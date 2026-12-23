import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../domain/entities/notification_settings.dart';
import '../cubit/notifications_cubit.dart';

/// Settings > Notifications: Money, Agents and Rates, each a switch, as on the iPhone. Turning on the rate alert
/// opens the rate to watch, suggested just above today's.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  static const groups = [
    ('Money', [Notice.received, Notice.payoutPaid, Notice.payoutRefunded]),
    ('Agents', [Notice.agentPaid, Notice.agentRefused, Notice.capAlmostReached]),
    ('Rates', [Notice.rateAlert, Notice.weeklySummary]),
  ];

  static Future<void> open(BuildContext context, {NotificationsCubit? cubit}) {
    final notifications = cubit ?? (getIt<NotificationsCubit>()..load());
    return Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => BlocProvider.value(value: notifications, child: const NotificationsScreen()),
          ),
        )
        .whenComplete(notifications.close);
  }

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _rate = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _rate.text = _shown(context.read<NotificationsCubit>().state);
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
  }

  @override
  void dispose() {
    _rate.dispose();
    _focus.dispose();
    super.dispose();
  }

  static String _shown(NotificationSettings settings) =>
      settings.rateAbove == null ? '' : NotificationSettings.whole(settings.rateAbove!);

  void _save() {
    final cubit = context.read<NotificationsCubit>();
    final value = double.tryParse(_rate.text.replaceAll(RegExp(r'\D'), ''));
    if (value == null || value <= 0) {
      _rate.text = _shown(cubit.state);
      return;
    }
    unawaited(cubit.setRate(value));
    _rate.text = NotificationSettings.whole(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<NotificationsCubit>();
    return BlocConsumer<NotificationsCubit, NotificationSettings>(
      listenWhen: (before, after) => before.rateAbove != after.rateAbove || before.rateCurrency != after.rateCurrency,
      listener: (_, settings) {
        if (!_focus.hasFocus) _rate.text = _shown(settings);
      },
      builder: (context, settings) => FliqScreen(
        title: 'Notifications',
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              for (final (title, notices) in NotificationsScreen.groups) ...[
                SectionLabel(title),
                GroupCard(
                  children: [
                    for (final notice in notices) ...[
                      _Toggle(
                        key: ValueKey('notice-${notice.name}'),
                        title: notice.title,
                        detail: notice == Notice.rateAlert ? settings.rateDetail ?? 'Pick a rate below' : notice.detail,
                        value: settings.isOn(notice),
                        onChanged: (on) => unawaited(cubit.turn(notice, on)),
                      ),
                      if (notice == Notice.rateAlert && settings.isOn(Notice.rateAlert))
                        _RateRow(
                          controller: _rate,
                          focus: _focus,
                          currency: settings.rateCurrency,
                          onCurrency: (currency) {
                            // ₦1,460 means nothing in shillings, so a new currency starts from its own rate.
                            if (currency != settings.rateCurrency) unawaited(cubit.suggestRate(currency));
                          },
                        ),
                    ],
                  ],
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Text(
                  'Saved to your fliq account, so they follow you to a new phone.',
                  style: TextStyle(fontSize: 12, color: c.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({super.key, required this.title, required this.value, required this.onChanged, this.detail});

  final String title;
  final String? detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 15, color: c.textPrimary)),
                    if (detail != null) ...[
                      const SizedBox(height: 2),
                      Text(detail!, style: TextStyle(fontSize: 13, color: c.textSecondary)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: value,
                activeTrackColor: c.confirmed,
                activeThumbColor: Colors.white,
                inactiveTrackColor: c.hairline,
                inactiveThumbColor: Colors.white,
                trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RateRow extends StatelessWidget {
  const _RateRow({required this.controller, required this.focus, required this.currency, required this.onCurrency});

  final TextEditingController controller;
  final FocusNode focus;
  final String currency;
  final ValueChanged<String> onCurrency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text('Alert me above', style: TextStyle(fontSize: 15, color: c.textPrimary)),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('rate-currency'),
            color: c.surfaceRaised,
            onSelected: onCurrency,
            itemBuilder: (_) => [
              for (final code in NotificationSettings.alertable)
                PopupMenuItem(
                  value: code,
                  child: Text(NotificationSettings.symbol(code), style: TextStyle(color: c.textPrimary)),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Text(
                NotificationSettings.symbol(currency),
                style: TextStyle(fontSize: 15, color: c.textSecondary),
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Semantics(
              label: 'Rate to alert above',
              child: TextField(
                key: const ValueKey('rate-above'),
                controller: controller,
                focusNode: focus,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.right,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => focus.unfocus(),
                style: TextStyle(fontSize: 15, color: c.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '1,500',
                  hintStyle: TextStyle(color: c.textTertiary),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
