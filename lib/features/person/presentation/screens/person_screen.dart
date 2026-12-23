import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/day_title.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../../pay/presentation/cubit/pay_cubit.dart';
import '../../domain/entities/conversation.dart';
import '../widgets/message_bubble.dart';

class PersonScreen extends StatefulWidget {
  const PersonScreen({super.key, required this.person});

  final PersonPayee person;

  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends State<PersonScreen> {
  final _amount = TextEditingController();

  PersonPayee get _person => widget.person;

  String get _name => _person.displayName ?? '@${_person.handle}';

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  PayCubit get _pay => context.read<PayCubit>();

  void _fill(String amount) => _pay.amountChanged(amount);

  /// Keeps the field in step when the amount comes from a chip, a pay link or a send that cleared it.
  void _sync(BuildContext context, PayState pay) {
    if (_amount.text == pay.amount) return;
    _amount.value = TextEditingValue(
      text: pay.amount,
      selection: TextSelection.collapsed(offset: pay.amount.length),
    );
  }

  /// Sends straight from the chat, as the iPhone: draft, approve with the passkey, then the bubble shows.
  Future<void> _send() async {
    final pay = _pay;
    if (!pay.state.canReview) return;
    FocusScope.of(context).unfocus();
    final activity = context.read<ActivityCubit>();
    final sent = await pay.send();
    if (!sent || !mounted) return;
    await Future.wait([activity.refresh(), pay.loadBalance()]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PersonAvatar(name: _name, photoUrl: _person.photoUrl, size: 28),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
      body: Ground(
        child: SafeArea(
          child: BlocBuilder<ActivityCubit, ActivityState>(
            builder: (context, state) {
              final messages = state.withPerson(_person.handle);
              return BlocConsumer<PayCubit, PayState>(
                listenWhen: (before, now) => before.amount != now.amount,
                listener: _sync,
                builder: (context, pay) => Column(
                  children: [
                    Expanded(
                      child: ListView(
                        reverse: true,
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          if (pay.isSending) MessageBubble.sending(usd: DollarAmount.decimal(pay.cents)),
                          ..._thread(messages).reversed,
                          _profile(isEmpty: messages.isEmpty && !pay.isSending, state: state),
                        ],
                      ),
                    ),
                    _composer(Conversation.suggestions(messages), pay),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _thread(List<ActivityItem> messages) {
    final rows = <Widget>[];
    for (final (index, item) in messages.indexed) {
      final previous = index > 0 ? messages[index - 1] : null;
      if (previous == null || !_sameDay(previous.at, item.at)) rows.add(DayLabel(day: item.at));
      final next = index + 1 < messages.length ? messages[index + 1] : null;
      final endsRun = next == null || next.isIncoming != item.isIncoming || !_sameDay(next.at, item.at);
      rows.add(MessageBubble(item: item, showsCaption: endsRun || item.isStopped));
    }
    return rows;
  }

  static bool _sameDay(DateTime a, DateTime b) => DayTitle.day(a) == DayTitle.day(b);

  Widget _profile({required bool isEmpty, required ActivityState state}) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 28),
    child: Column(
      children: [
        PersonAvatar(name: _name, photoUrl: _person.photoUrl, size: 56),
        const SizedBox(height: 8),
        Text('@${_person.handle}', style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
        if (isEmpty && state.hasLoaded) ...[
          const SizedBox(height: 24),
          const Text('No payments yet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            'Send $_name dollars like a message. It lands in seconds, with no fee.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
          ),
        ],
      ],
    ),
  );

  Widget _composer(List<String> suggestions, PayState pay) {
    final canSend = pay.canReview;
    final available = pay.availableCents;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [context.colors.canvas.withAlpha(0x00), context.colors.canvas.withAlpha(0xD9)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [for (final amount in suggestions) _chip(Conversation.dollars(amount), amount)]),
          ),
          if (pay.error != null) ...[
            const SizedBox(height: 8),
            Text(pay.error!, style: TextStyle(fontSize: 13, color: context.colors.warning)),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Glass(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '\$',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: TextField(
                          controller: _amount,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          enabled: !pay.isSending,
                          onChanged: _pay.amountChanged,
                          cursorColor: context.colors.textPrimary,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: context.colors.textTertiary,
                            ),
                            filled: false,
                            isCollapsed: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                      if (available != null)
                        Text(
                          'You have ${Conversation.dollars(DollarAmount.decimal(available))}',
                          maxLines: 1,
                          style: TextStyle(fontSize: 12, color: context.colors.textTertiary),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: 'Send',
                child: Pressable(
                  onTap: canSend ? _send : null,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: canSend || pay.isSending ? context.colors.inverse : context.colors.glassFill,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.colors.glassStroke),
                    ),
                    alignment: Alignment.center,
                    child: pay.isSending
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.onInverse),
                          )
                        : FliqIcon(
                            'arrow.up',
                            size: 18,
                            color: canSend ? context.colors.onInverse : context.colors.textTertiary,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String amount) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Pressable(
      onTap: () => _fill(amount),
      child: Glass(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(
          label,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
        ),
      ),
    ),
  );
}
