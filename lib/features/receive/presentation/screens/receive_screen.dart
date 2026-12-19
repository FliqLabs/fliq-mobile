import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../cubit/receive_cubit.dart';
import '../widgets/arriving_view.dart';
import '../widgets/chain_logo.dart';
import '../widgets/network_picker.dart';

/// Money in from another wallet or exchange: pick the network, then copy, share or scan the address. Once the
/// transfer is seen, Arriving follows it into the balance.
class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({super.key});

  static String short(String address) =>
      address.length <= 16 ? address : '${address.substring(0, 8)}…${address.substring(address.length - 5)}';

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
        if (state.arriving) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) cubit.backToAddress();
            },
            child: FliqScreen(
              title: ArrivingView.title(state.stage),
              actions: [
                IconButton(
                  tooltip: 'Close',
                  icon: const FliqIcon('xmark'),
                  onPressed: () => context.go(Routes.home),
                ),
              ],
              body: ArrivingView(
                state: state,
                onDone: () => context.go(Routes.home),
                onNewAddress: () => unawaited(cubit.newAddress()),
              ),
            ),
          );
        }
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
              isLoading: state.isReserving,
              onPressed: () => unawaited(cubit.newAddress()),
            ),
            ReceiveLoad.ready => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrimaryButton(
                  label: _copied ? 'Copied' : 'Copy address',
                  onPressed: address == null ? null : () => _copy(address),
                ),
                const SizedBox(height: 10),
                PrimaryButton(label: 'Request an amount', filled: false, onPressed: () => context.push(Routes.request)),
              ],
            ),
            _ => null,
          },
          body: switch (state.load) {
            ReceiveLoad.ready => _Address(
              state: state,
              copied: _copied,
              onCopy: _copy,
              onChoose: () => unawaited(_choose(state)),
            ),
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
                    const SizedBox(height: 16),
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
  const _Address({required this.state, required this.copied, required this.onCopy, required this.onChoose});

  final ReceiveState state;
  final bool copied;
  final ValueChanged<String> onCopy;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    final name = user?.displayName ?? user?.fliqName;
    final source = state.source;
    final address = state.canCopy ? state.address : null;
    final arrival = state.arrival;
    final problem = state.problem;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        Text(
          'Receive ${source.token}',
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.7),
        ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: 'Network: ${source.chain}. Change network',
          excludeSemantics: true,
          child: Pressable(
            onTap: onChoose,
            child: Row(
              children: [
                Text(
                  'on the',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
                ),
                const SizedBox(width: 6),
                ChainLogo(source: source),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${source.chain} network',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 4),
                FliqIcon('chevron.up.chevron.down', size: 18, color: context.colors.textSecondary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Glass(
          radius: 28,
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  height: 132,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PersonAvatar(name: name ?? 'f', size: 26),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              name ?? 'Your balance',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const Text('Address', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      _AddressLine(state: state, copied: copied, onCopy: onCopy),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox.square(
                dimension: 132,
                child: switch (address) {
                  final address? => QrImageView(
                    data: address,
                    size: 132,
                    padding: EdgeInsets.zero,
                    eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: context.colors.textPrimary),
                    dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  _ when state.addressClosed => FliqIcon('lock', size: 28, color: context.colors.textMuted),
                  _ when state.isReserving => const Center(
                    child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ],
          ),
        ),
        if (state.wallet?.canReceive == false)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'Your account is still being set up. Try again in a minute.',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.warning),
            ),
          ),
        if (state.deposit?.memo case final memo? when address != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'Memo $memo',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.warning),
            ),
          ),
        const SizedBox(height: 18),
        DetailCard(
          rows: [
            DetailRow(label: 'USD equivalent', value: '1 ${source.token} ≈ \$1.00'),
            DetailRow(label: 'Minimum amount', value: state.minimum),
            DetailRow(label: 'Fees', value: state.fee),
            DetailRow(label: 'Arrives in', value: state.arrivesIn),
          ],
        ),
        if (arrival != null)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Row(
              children: [
                FliqIcon('arrow.down.circle', size: 18, color: context.colors.confirmed),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    arrival,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.confirmed),
                  ),
                ),
              ],
            ),
          ),
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Text(problem, style: TextStyle(fontSize: 14, color: context.colors.warning)),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: FliqIcon('exclamationmark.triangle.fill', size: 16, color: context.colors.warning),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  state.note,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.warning),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddressLine extends StatelessWidget {
  const _AddressLine({required this.state, required this.copied, required this.onCopy});

  final ReceiveState state;
  final bool copied;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final quiet = TextStyle(fontSize: 15, color: context.colors.textSecondary);
    final address = state.address;
    if (address == null) {
      if (state.addressClosed) {
        return Text(
          'Closed',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.colors.textSecondary),
        );
      }
      if (state.isReserving) return Text('Getting your address…', style: quiet);
      return Text('Pick a network', style: quiet);
    }
    return Pressable(
      onTap: state.canCopy ? () => onCopy(address) : null,
      child: Row(
        children: [
          Flexible(
            child: Text(
              ReceiveScreen.short(address),
              maxLines: 1,
              style: TextStyle(fontSize: 15, fontFamily: 'monospace', color: context.colors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          FliqIcon(
            copied ? 'checkmark' : 'doc.on.doc',
            size: 17,
            color: context.colors.textSecondary,
            semanticLabel: copied ? 'Address copied' : 'Copy address',
          ),
        ],
      ),
    );
  }
}
