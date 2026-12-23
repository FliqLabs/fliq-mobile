import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/format/fliq_handle.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_qr.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/fliq_user_mark.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../cubit/receive_cubit.dart';
import '../widgets/chain_logo.dart';
import '../widgets/network_picker.dart';

/// External wallet: money in from another wallet or exchange, as the iPhone's DollarReceiveView. Pick the network,
/// then copy, share or scan the address. The network sits under the title, one card holds the address and its QR
/// code, then what to know before sending.
class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({super.key});

  static String short(String address) =>
      address.length > 14 ? '${address.substring(0, 6)}…${address.substring(address.length - 5)}' : address;

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<ReceiveScreen> {
  var _copied = false;
  Timer? _uncopy;

  void _copy(String address) {
    unawaited(Clipboard.setData(ClipboardData(text: address)));
    unawaited(HapticFeedback.lightImpact());
    setState(() => _copied = true);
    _uncopy?.cancel();
    _uncopy = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _choose(ReceiveState state) async {
    final cubit = context.read<ReceiveCubit>();
    final picked = await NetworkPicker.show(context, networks: state.networks, selected: state.source);
    if (picked != null) await cubit.pick(picked);
  }

  @override
  void dispose() {
    _uncopy?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReceiveCubit, ReceiveState>(
      // A new address starts uncopied, so "Copied" never vouches for one the user has not copied.
      listenWhen: (before, now) => before.address != now.address,
      listener: (_, _) => setState(() => _copied = false),
      builder: (context, state) {
        final cubit = context.read<ReceiveCubit>();
        final address = state.canCopy ? state.address : null;
        return FliqScreen(
          actions: [
            if (address != null)
              IconButton(
                tooltip: 'Share address',
                icon: const FliqIcon('square.and.arrow.up'),
                onPressed: () => unawaited(SharePlus.instance.share(ShareParams(text: address))),
              ),
          ],
          bottom: switch (state.load) {
            ReceiveLoad.ready when state.addressClosed => PrimaryButton(
              label: 'Get a new address',
              onPressed: state.isReserving ? null : () => unawaited(cubit.newAddress()),
            ),
            ReceiveLoad.ready => PrimaryButton(
              label: _copied ? 'Copied' : 'Copy address',
              onPressed: address == null ? null : () => _copy(address),
            ),
            _ => null,
          },
          body: switch (state.load) {
            ReceiveLoad.ready => _Address(state: state, onChoose: () => unawaited(_choose(state))),
            ReceiveLoad.failed => Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "We couldn't load your address. Try again in a moment.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.colors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(label: 'Try again', filled: false, onPressed: () => unawaited(cubit.load())),
                  ],
                ),
              ),
            ),
            ReceiveLoad.loading => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          },
        );
      },
    );
  }
}

class _Address extends StatelessWidget {
  const _Address({required this.state, required this.onChoose});

  final ReceiveState state;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final source = state.source;
    final arrival = state.arrival;
    final problem = state.problem;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Text('Receive ${source.token}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: 'Network: ${source.chain}. Change network',
          excludeSemantics: true,
          child: Pressable(
            onTap: onChoose,
            child: Row(
              children: [
                Text('on the', style: TextStyle(fontSize: 16, color: c.textSecondary)),
                const SizedBox(width: 6),
                ChainLogo(source: source, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${source.chain} network',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                  ),
                ),
                const SizedBox(width: 6),
                FliqIcon('chevron.up.chevron.down', size: 12, color: c.textPrimary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _Card(state: state),
        const SizedBox(height: 18),
        _Details(state: state),
        if (arrival != null) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              FliqIcon('arrow.down.circle', size: 16, color: c.confirmed),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  arrival,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.confirmed),
                ),
              ),
            ],
          ),
        ],
        if (problem != null) ...[
          const SizedBox(height: 18),
          Text(problem, style: TextStyle(fontSize: 14, color: c.warning)),
        ],
        if (state.deposit?.memo case final memo? when state.address != null) ...[
          const SizedBox(height: 18),
          Text(
            'Memo $memo',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.warning),
          ),
        ],
        const SizedBox(height: 18),
        Text(state.note, style: TextStyle(fontSize: 13, color: c.textMuted)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.state});

  final ReceiveState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user?.fliqName,
      _ => null,
    };
    final address = state.address;
    final canReceive = state.wallet?.canReceive != false;
    final quiet = TextStyle(fontSize: 15, color: c.textSecondary);
    return Glass(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name != null) ...[
                  Row(
                    children: [
                      const FliqUserMark(),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '@${FliqHandle.of(name)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                Text('Address', style: TextStyle(fontSize: 13, color: c.textSecondary)),
                const SizedBox(height: 4),
                switch (address) {
                  final address? => Text(
                    ReceiveScreen.short(address),
                    style: TextStyle(fontSize: 15, fontFamily: 'monospace', color: c.textPrimary),
                  ),
                  _ when state.addressClosed => Text(
                    'Closed',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textSecondary),
                  ),
                  _ when state.isReserving => Text('Getting your address…', style: quiet),
                  _ => Text('Pick a network', style: quiet),
                },
                if (!canReceive) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Your account is still being set up. Try again in a minute.',
                    style: TextStyle(fontSize: 13, color: c.warning),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox.square(
            dimension: 112,
            child: switch (address) {
              final address? when canReceive => FliqQr(
                text: address,
                color: c.textPrimary,
                center: ChainLogo(source: state.source, size: 24),
              ),
              _ when state.addressClosed => Center(child: FliqIcon('lock', size: 28, color: c.textMuted)),
              _ => const Center(
                child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.state});

  final ReceiveState state;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('USD equivalent', '1 ${state.source.token} ≈ \$1.00'),
      ('Minimum amount', state.minimum),
      ('Fees', state.fee),
      ('Arrives in', state.arrivesIn),
    ];
    return Glass(
      radius: 16,
      child: Column(
        children: [
          for (final (index, (title, value)) in rows.indexed)
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: index == rows.length - 1 ? null : Border(bottom: BorderSide(color: context.colors.hairline)),
              ),
              child: Row(
                children: [
                  Text(title, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
