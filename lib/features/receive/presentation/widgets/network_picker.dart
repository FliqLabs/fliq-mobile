import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/deposit_source.dart';
import 'chain_logo.dart';

/// Choose network: every dollar network money can come in on, grouped by token, the one on screen ticked.
class NetworkPicker extends StatelessWidget {
  const NetworkPicker({super.key, required this.networks, required this.selected});

  final List<DepositSource> networks;
  final DepositSource selected;

  static Future<DepositSource?> show(
    BuildContext context, {
    required List<DepositSource> networks,
    required DepositSource selected,
  }) => showModalBottomSheet<DepositSource>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => NetworkPicker(networks: networks, selected: selected),
  );

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.85;
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(maxHeight: height),
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        decoration: BoxDecoration(color: context.colors.sheet, borderRadius: BorderRadius.circular(36)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SizedBox(width: 40),
                const Expanded(
                  child: Text(
                    'Choose network',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
                Pressable(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
                    child: FliqIcon('xmark',
                      size: 18,
                      color: context.colors.textPrimary,
                      semanticLabel: 'Close',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final token in const ['usdc', 'usdt'])
                    if (networks.where((n) => n.tokenId == token).toList() case final items when items.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                        child: Text(
                          token.toUpperCase(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                      Glass(
                        radius: 20,
                        child: Column(
                          children: [
                            for (final (index, source) in items.indexed) ...[
                              if (index > 0)
                                Container(
                                  height: 1,
                                  margin: const EdgeInsets.only(left: 64),
                                  color: context.colors.listDivider,
                                ),
                              _NetworkRow(
                                source: source,
                                isSelected: source.id == selected.id,
                                onTap: () => Navigator.of(context).pop(source),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetworkRow extends StatelessWidget {
  const _NetworkRow({required this.source, required this.isSelected, required this.onTap});

  final DepositSource source;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          ChainLogo(source: source, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(source.chain, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(source.eta, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
              ],
            ),
          ),
          if (isSelected) FliqIcon('checkmark', size: 20, color: context.colors.confirmed),
        ],
      ),
    ),
  );
}
