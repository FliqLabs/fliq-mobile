import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Settings > How your money is held: where the money sits, in plain words, as on the iPhone.
class CustodySheet extends StatelessWidget {
  const CustodySheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) => const CustodySheet(),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = TextStyle(fontSize: 15, color: c.textSecondary);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How your money is held',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          Text(
            'Your dollars are USDC on Solana, in your own wallet secured by your passkey and set up through Turnkey. '
            'Money only moves when you approve it on your device, or when an agent pays within the limits you set.',
            style: body,
          ),
          const SizedBox(height: 14),
          Text("fliq doesn't hold your money and never sees your wallet's private key.", style: body),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
