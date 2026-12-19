import 'package:flutter/material.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/logo_stack.dart';
import '../../../../core/widgets/nigeria_flag.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/sheet_row.dart';

class AddMoneyChoice extends StatelessWidget {
  const AddMoneyChoice({super.key});

  static Future<String?> show(BuildContext context) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddMoneyChoice(),
  );

  @override
  Widget build(BuildContext context) {
    void pick(String route) => Navigator.of(context).pop(route);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        decoration: BoxDecoration(color: context.colors.sheet, borderRadius: BorderRadius.circular(36)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Pressable(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
                  child: FliqIcon('xmark', size: 18, color: context.colors.textPrimary),
                ),
              ),
            ),
            Glass.circle(size: 64, child: FliqIcon('plus', size: 30, color: context.colors.textSecondary)),
            const SizedBox(height: 16),
            const Text('Add money', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
            const SizedBox(height: 6),
            Text(
              'It lands in your balance as dollars.',
              style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
            ),
            const SizedBox(height: 24),
            Glass(
              radius: 24,
              child: Column(
                children: [
                  SheetRow(
                    title: 'Bank transfer',
                    detail: 'Pay in naira from any Nigerian bank',
                    mark: const NigeriaFlag(),
                    trailing: const LogoStack(
                      size: 20,
                      assets: [
                        'assets/logos/banks/gtbank.png',
                        'assets/logos/banks/opay.png',
                        'assets/logos/banks/access-bank.png',
                      ],
                    ),
                    onTap: () => pick(Routes.addMoney),
                  ),
                  const SheetDivider(),
                  SheetRow(
                    title: 'From another app',
                    detail: 'From any wallet or exchange',
                    mark: FliqIcon('wallet.bifold', size: 24, color: context.colors.textPrimary),
                    onTap: () => pick(Routes.receive),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
