import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../domain/entities/money_wallet.dart';
import '../cubit/receive_cubit.dart';

class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({super.key});

  static String short(String address) =>
      address.length <= 16 ? address : '${address.substring(0, 8)}…${address.substring(address.length - 5)}';

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<ReceiveScreen> {
  var _copied = false;

  void _copy(String address) {
    unawaited(Clipboard.setData(ClipboardData(text: address)));
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReceiveCubit, ReceiveState>(
      builder: (context, state) {
        final wallet = state.wallet;
        return FliqScreen(
          actions: [
            if (wallet != null)
              IconButton(
                tooltip: 'Share address',
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () => unawaited(SharePlus.instance.share(ShareParams(text: wallet.address))),
              ),
          ],
          bottom: wallet == null
              ? null
              : PrimaryButton(label: _copied ? 'Copied' : 'Copy address', onPressed: () => _copy(wallet.address)),
          body: switch (state) {
            ReceiveState(:final wallet?) => _Address(wallet: wallet, copied: _copied, onCopy: _copy),
            ReceiveState(:final error?) => Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(label: 'Try again', filled: false, onPressed: context.read<ReceiveCubit>().load),
                  ],
                ),
              ),
            ),
            _ => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          },
        );
      },
    );
  }
}

class _Address extends StatelessWidget {
  const _Address({required this.wallet, required this.copied, required this.onCopy});

  final MoneyWallet wallet;
  final bool copied;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    final name = user?.displayName ?? user?.fliqName;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        const Text('Receive USDC', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.7)),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text(
              'on the',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 6),
            ClipOval(child: Image.asset('assets/logos/chains/solana.png', width: 22, height: 22)),
            const SizedBox(width: 6),
            const Text('Solana network', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
          ],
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
                      Pressable(
                        onTap: () => onCopy(wallet.address),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                ReceiveScreen.short(wallet.address),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontFamily: 'monospace',
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              copied ? Icons.check_rounded : Icons.copy_rounded,
                              size: 17,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              QrImageView(
                data: wallet.address,
                size: 132,
                padding: EdgeInsets.zero,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.white),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        if (!wallet.canReceive)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text(
              'Your account is still being set up. Try again in a minute.',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.warning),
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_rounded, size: 16, color: AppColors.warning),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Only USDC on Solana. Anything else sent here cannot be recovered.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.warning),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const DetailRow(label: 'Arrives as', value: 'USDC in your balance'),
        const DetailRow(label: 'Network', value: 'Solana'),
      ],
    );
  }
}
