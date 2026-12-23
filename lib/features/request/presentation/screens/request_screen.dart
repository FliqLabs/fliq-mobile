import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/format/fliq_handle.dart';
import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/payment_request.dart';
import '../cubit/request_cubit.dart';

/// Ask for an amount, then share the link it makes and watch it get paid.
class RequestScreen extends StatelessWidget {
  const RequestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RequestCubit, RequestFlowState>(
      listenWhen: (before, now) =>
          before.request?.state != now.request?.state && now.request?.state == RequestState.paid,
      listener: (_, _) => unawaited(HapticFeedback.mediumImpact()),
      builder: (context, state) => FliqScreen(
        title: 'Request',
        actions: [
          if (state.stage != RequestStage.link)
            IconButton(
              tooltip: 'Your requests',
              icon: const FliqIcon('doc.text'),
              onPressed: () => context.push(Routes.requests),
            ),
        ],
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: switch (state.request) {
            final request? when state.stage == RequestStage.link => _Link(request: request, state: state),
            _ => _Asking(state: state),
          },
        ),
      ),
    );
  }
}

class _Asking extends StatefulWidget {
  const _Asking({required this.state});

  final RequestFlowState state;

  @override
  State<_Asking> createState() => _AskingState();
}

class _AskingState extends State<_Asking> {
  late final _note = TextEditingController(text: widget.state.note);
  final _noteFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _noteFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  void _delete(RequestCubit cubit) {
    final amount = widget.state.amount;
    if (amount.isEmpty) return;
    cubit.amountChanged(amount.substring(0, amount.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RequestCubit>();
    final state = widget.state;
    return Column(
      children: [
        const Spacer(),
        Text('You ask for', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const SizedBox(height: 12),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _noteFocus.unfocus,
          child: HeroAmount(
            symbol: '\$',
            value: state.amount.isEmpty ? '0' : state.amount,
            color: state.amount.isEmpty ? context.colors.textDisabled : context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Glass(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              key: const Key('request.note'),
              controller: _note,
              focusNode: _noteFocus,
              onChanged: cubit.noteChanged,
              maxLength: RequestFlowState.maxNote,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.done,
              style: TextStyle(fontSize: 16, color: context.colors.textPrimary),
              decoration: InputDecoration(
                hintText: "What's it for?",
                hintStyle: TextStyle(color: context.colors.textTertiary),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                counterText: '',
                isCollapsed: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
        const Spacer(),
        if (!_noteFocus.hasFocus) ...[
          AmountKeypad(
            onKey: (key) => cubit.amountChanged('${state.amount}$key'),
            onDelete: () => _delete(cubit),
            onClear: () => cubit.amountChanged(''),
          ),
          const SizedBox(height: 8),
        ],
        if (state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.warning),
            ),
          ),
        PrimaryButton(
          label: 'Make a pay link',
          isLoading: state.stage == RequestStage.creating,
          onPressed: state.canCreate ? () => unawaited(cubit.create()) : null,
        ),
      ],
    );
  }
}

class _Link extends StatefulWidget {
  const _Link({required this.request, required this.state});

  final PaymentRequest request;
  final RequestFlowState state;

  @override
  State<_Link> createState() => _LinkState();
}

class _LinkState extends State<_Link> {
  var _copied = false;
  Timer? _uncopy;

  @override
  void dispose() {
    _uncopy?.cancel();
    super.dispose();
  }

  void _copy(String link) {
    unawaited(Clipboard.setData(ClipboardData(text: link)));
    unawaited(HapticFeedback.lightImpact());
    setState(() => _copied = true);
    _uncopy?.cancel();
    _uncopy = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _share(PaymentRequest request) {
    final message = request.note.isEmpty ? 'Pay me on fliq' : request.note;
    unawaited(SharePlus.instance.share(ShareParams(text: '$message\n${request.link}')));
  }

  Future<void> _cancel(RequestCubit cubit) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.colors.sheet,
        title: const Text('Cancel this request?'),
        content: const Text('The link stops taking payments. Anyone who opens it is told it was cancelled.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Cancel request', style: TextStyle(color: context.colors.danger)),
          ),
        ],
      ),
    );
    if (sure ?? false) await cubit.cancel();
  }

  void _done() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RequestCubit>();
    final request = widget.request;
    final (status, statusColor) = switch (request.state) {
      RequestState.open => ('Waiting for payment', context.colors.textSecondary),
      RequestState.paid => ('Paid', context.colors.confirmed),
      RequestState.cancelled => ('Cancelled', context.colors.textTertiary),
    };
    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          status,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: statusColor),
        ),
        const SizedBox(height: 6),
        HeroAmount(
          symbol: '\$',
          value: Money.amount(request.amount),
          color: request.state == RequestState.cancelled ? context.colors.textTertiary : null,
        ),
        if (request.note.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            request.note,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
          ),
        ],
        const SizedBox(height: 24),
        Glass(
          radius: 28,
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: _Card(request: request),
          ),
        ),
        const Spacer(),
        if (widget.state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.warning),
            ),
          ),
        if (request.isOpen) ...[
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: _copied ? 'Copied' : 'Copy link',
                  icon: _copied ? 'checkmark' : 'doc.on.doc',
                  onPressed: () => _copy(request.link),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'Share link',
                excludeSemantics: true,
                child: Pressable(
                  onTap: () => _share(request),
                  child: Glass.circle(
                    size: 54,
                    child: FliqIcon('square.and.arrow.up', size: 22, color: context.colors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: widget.state.isCancelling ? null : () => unawaited(_cancel(cubit)),
            child: Text(
              widget.state.isCancelling ? 'Cancelling…' : 'Cancel request',
              style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
            ),
          ),
        ] else
          PrimaryButton(label: 'Done', onPressed: _done),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.request});

  final PaymentRequest request;

  @override
  Widget build(BuildContext context) {
    if (request.paid case final paid?) {
      return Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: context.colors.confirmed, shape: BoxShape.circle),
            child: FliqIcon('checkmark', size: 44, color: context.colors.canvas),
          ),
          const SizedBox(height: 16),
          Text(
            '${Money.dollars(paid.landed)} landed in your balance',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            switch (paid.payer) {
              null => '${paid.token} on ${paid.chain}',
              // A fliq account shows as its handle, never the account under the hood.
              final payer when payer.endsWith('.near') =>
                'from @${FliqHandle.of(payer)} · ${paid.token} on ${paid.chain}',
              final payer => 'from $payer · ${paid.token} on ${paid.chain}',
            },
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
        ],
      );
    }
    if (request.state == RequestState.cancelled) {
      return Column(
        children: [
          FliqIcon('link.slash', size: 40, color: context.colors.textTertiary),
          const SizedBox(height: 14),
          Text(
            'This link no longer takes payments.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
          ),
        ],
      );
    }
    return Column(
      children: [
        SizedBox.square(
          dimension: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              QrImageView(
                data: request.link,
                size: 200,
                padding: EdgeInsets.zero,
                errorCorrectionLevel: QrErrorCorrectLevel.H,
                eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: context.colors.textPrimary),
                dataModuleStyle: QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: context.colors.textPrimary,
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: context.colors.field, shape: BoxShape.circle),
                child: FliqIcon('link', size: 22, color: context.colors.textPrimary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            request.shortLink,
            maxLines: 1,
            style: TextStyle(fontSize: 14, fontFamily: 'monospace', color: context.colors.textSecondary),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Anyone can pay it from any chain. It lands in your balance as dollars.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
        ),
      ],
    );
  }
}
