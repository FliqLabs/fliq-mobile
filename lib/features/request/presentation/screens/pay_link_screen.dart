import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../../pay/presentation/cubit/pay_cubit.dart';
import '../../../person/presentation/screens/person_screen.dart';
import '../cubit/pay_link_cubit.dart';

/// Someone's pay link, opened in the app: the chat with the person who asked is already open, and the amount fills in
/// once the request is read, as the iPhone. A request that can't be paid steps back out with the reason.
class PayLinkScreen extends StatelessWidget {
  const PayLinkScreen({super.key, required this.person});

  final PersonPayee person;

  /// "25" for whole dollars, "12.50" otherwise, as Pay's amount is typed.
  static String typed(String decimal) {
    final text = DollarAmount.decimal(Money.cents(decimal));
    return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
  }

  Future<void> _refuse(BuildContext context, String message) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.colors.sheet,
        title: const Text('Payment request'),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
    if (context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) => BlocListener<PayLinkCubit, PayLinkState>(
    listener: (context, state) {
      switch (state) {
        case PayLinkReady(:final request):
          final pay = context.read<PayCubit>();
          if (pay.state.amount.isEmpty) pay.amountChanged(typed(request.amount));
        case PayLinkProblem(:final message):
          unawaited(_refuse(context, message));
        case PayLinkChecking() || PayLinkUnchecked():
          break;
      }
    },
    child: PersonScreen(person: person),
  );
}
