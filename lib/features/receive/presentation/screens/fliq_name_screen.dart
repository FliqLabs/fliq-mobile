import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/format/fliq_handle.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_qr.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/fliq_user_mark.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';

/// The user's fliq name as a card to share, as the iPhone's FliqNameCardView. fliq users pay it instantly.
class FliqNameScreen extends StatefulWidget {
  const FliqNameScreen({super.key});

  /// "@ada": the handle only, never the account under the hood.
  static String display(String name) => '@${FliqHandle.of(name)}';

  @override
  State<FliqNameScreen> createState() => _FliqNameScreenState();
}

class _FliqNameScreenState extends State<FliqNameScreen> {
  var _copied = false;

  @override
  Widget build(BuildContext context) {
    final name = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user?.fliqName,
      _ => null,
    };
    final shown = name == null ? '' : FliqNameScreen.display(name);
    return FliqScreen(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            const Text(
              'Your fliq name',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6),
            ),
            const SizedBox(height: 6),
            Text(
              'Anyone on fliq pays you instantly, with no fee.',
              style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
            ),
            const SizedBox(height: 24),
            Glass(
              radius: 28,
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (name != null)
                    SizedBox.square(
                      dimension: 210,
                      child: FliqQr(
                        text: FliqHandle.of(name),
                        color: context.colors.textPrimary,
                        label: 'QR code of your fliq name',
                        center: const FliqUserMark(size: 46),
                      ),
                    ),
                  const SizedBox(height: 18),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(shown, maxLines: 1, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: _copied ? 'Copied' : 'Copy fliq name',
                    icon: _copied ? 'checkmark' : 'doc.on.doc',
                    onPressed: name == null
                        ? null
                        : () {
                            unawaited(Clipboard.setData(ClipboardData(text: shown)));
                            unawaited(HapticFeedback.lightImpact());
                            setState(() => _copied = true);
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: 'Share name',
                  excludeSemantics: true,
                  child: Pressable(
                    onTap: name == null
                        ? null
                        : () => unawaited(SharePlus.instance.share(ShareParams(text: 'Pay me on fliq: $shown'))),
                    child: Glass.circle(
                      size: 56,
                      child: FliqIcon('square.and.arrow.up', size: 22, color: context.colors.textPrimary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PrimaryButton(label: 'Request an amount', filled: false, onPressed: () => context.push(Routes.request)),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
