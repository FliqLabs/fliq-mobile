import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/day_title.dart';
import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/pay_args.dart';
import '../../../pay/domain/entities/payee.dart';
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

  Future<void> _send(String amount) async {
    final activity = context.read<ActivityCubit>();
    await context.push(Routes.pay, extra: PayArgs(_person, amount: amount));
    await activity.refresh();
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
              return Column(
                children: [
                  Expanded(
                    child: ListView(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        ..._thread(messages).reversed,
                        _profile(isEmpty: messages.isEmpty, state: state),
                      ],
                    ),
                  ),
                  _composer(Conversation.lastSentUsd(messages)),
                ],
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

  Widget _composer(String? again) {
    final canSend = DollarAmount.cents(_amount.text) > 0;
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
            child: Row(
              children: [
                if (again != null) _chip('${Money.dollars(again)} again', again),
                for (final dollars in Conversation.quickDollars) _chip('\$$dollars', '$dollars'),
              ],
            ),
          ),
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
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _amount,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setState(() {}),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Pressable(
                onTap: canSend ? () => _send(_amount.text) : null,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: canSend ? context.colors.inverse : context.colors.glassFill,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.colors.glassStroke),
                  ),
                  child: FliqIcon(
                    'arrow.up',
                    size: 20,
                    color: canSend ? context.colors.onInverse : context.colors.textTertiary,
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
      onTap: () => _send(amount),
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
