import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/money_wallet.dart';
import '../cubit/receive_cubit.dart';

class ReceiveScreen extends StatelessWidget {
  const ReceiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('From another app')),
      extendBodyBehindAppBar: true,
      body: Ground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: BlocBuilder<ReceiveCubit, ReceiveState>(
              builder: (context, state) => switch (state) {
                ReceiveState(:final wallet?) => _Address(wallet: wallet),
                ReceiveState(:final error?) => Center(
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
                _ => const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Address extends StatelessWidget {
  const _Address({required this.wallet});

  final MoneyWallet wallet;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: QrImageView(data: wallet.address, size: 200, padding: EdgeInsets.zero),
        ),
        const SizedBox(height: 20),
        const Text('Send USDC on Solana to this address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SelectableText(
          wallet.address,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, fontFamily: 'monospace', color: AppColors.textSecondary),
        ),
        if (!wallet.canReceive)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Your account is still being set up. Try again in a minute.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.warning),
            ),
          ),
        const Spacer(),
        const Text(
          'Only USDC on Solana. Anything else sent here cannot be recovered.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.warning),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Copy',
                icon: Icons.copy_rounded,
                onPressed: () {
                  unawaited(Clipboard.setData(ClipboardData(text: wallet.address)));
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('Address copied')));
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Share',
                icon: Icons.ios_share_rounded,
                filled: false,
                onPressed: () => unawaited(SharePlus.instance.share(ShareParams(text: wallet.address))),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
