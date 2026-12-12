import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/pay_args.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../../pay/presentation/widgets/payee_header.dart';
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

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _send(String amount) async {
    final activity = context.read<ActivityCubit>();
    await context.push(Routes.pay, extra: PayArgs(widget.person, amount: amount));
    await activity.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      extendBodyBehindAppBar: true,
      body: Ground(
        child: SafeArea(
          child: BlocBuilder<ActivityCubit, ActivityState>(
            builder: (context, state) {
              final messages = state.withPerson(widget.person.handle);
              final again = Conversation.lastSentUsd(messages);
              return Column(
                children: [
                  PayeeHeader(payee: widget.person),
                  Expanded(
                    child: messages.isEmpty
                        ? Center(
                            child: Text(
                              state.hasLoaded ? 'No payments with ${widget.person.name} yet.' : '',
                              style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
                            ),
                          )
                        : ListView(
                            reverse: true,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            children: [for (final item in messages.reversed) MessageBubble(item: item)],
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _amount,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(hintText: 'Amount in dollars', prefixText: '\$'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 110,
                              child: PrimaryButton(
                                label: 'Send',
                                onPressed: DollarAmount.cents(_amount.text) > 0 ? () => _send(_amount.text) : null,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, String amount) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ActionChip(
      label: Text(label),
      onPressed: () => _send(amount),
      backgroundColor: AppColors.surfaceRaised,
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
  );
}
