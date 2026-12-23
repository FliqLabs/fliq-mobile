import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../earn/presentation/widgets/earn_parts.dart';
import '../../domain/entities/referral.dart';
import '../cubit/invite_code_cubit.dart';
import '../cubit/invite_cubit.dart';
import '../widgets/invite_code_sheet.dart';

typedef InviteCodeFactory = InviteCodeCubit Function();

/// Invite friends: the headline reward, how it works, what it has earned, the friends who came, and the link to
/// share. One job per screen: the points and the link are the whole story. Matches the iPhone's InviteView.
class InviteScreen extends StatelessWidget {
  const InviteScreen({super.key, this.codes, this.showsBack = true});

  final InviteCodeFactory? codes;
  final bool showsBack;

  Future<void> _addCode(BuildContext context) async {
    final invite = context.read<InviteCubit>();
    final cubit = codes?.call() ?? getIt<InviteCodeCubit>();
    await InviteCodeSheet.show(context, cubit);
    await cubit.close();
    await invite.load();
  }

  Future<void> _share(BuildContext context) async {
    final cubit = context.read<InviteCubit>();
    final link = cubit.state.overview?.link;
    if (link == null) return;
    await SharePlus.instance.share(ShareParams(text: '${cubit.shareMessage} $link', subject: 'Join me on fliq'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.watch<InviteCubit>().state;
    final overview = state.overview;
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    return FliqScreen(
      title: 'Invite friends',
      showsBack: showsBack,
      body: RefreshIndicator(
        color: c.textPrimary,
        backgroundColor: c.surface,
        onRefresh: context.read<InviteCubit>().load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            if (overview != null) ...[
              const SizedBox(height: 28),
              _Hero(overview: overview, name: user?.displayName ?? user?.fliqName ?? 'you', photoUrl: user?.photoUrl),
              const SizedBox(height: 36),
              EarnRise(order: 2, child: _Steps(overview: overview)),
              const SizedBox(height: 20),
              EarnRise(order: 3, child: _Totals(overview: overview)),
              if (overview.canSetInviter) ...[
                const SizedBox(height: 20),
                EarnRise(order: 4, child: _AddCode(onTap: () => unawaited(_addCode(context)))),
              ],
              if (overview.inviter case final inviter?) ...[
                const SizedBox(height: 20),
                EarnRise(order: 4, child: _InvitedBy(inviter: inviter)),
              ],
              const SizedBox(height: 32),
              EarnRise(order: 5, child: _Friends(overview: overview)),
            ] else if (state.failed)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Text(
                  "We couldn't load your invite link just now. Pull down to try again.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: c.textSecondary),
                ),
              )
            else
              const _Loading(),
          ],
        ),
      ),
      bottom: overview?.link == null
          ? null
          : EarnRise(
              order: 1,
              child: _LinkBar(
                link: overview!.shownLink ?? '',
                copied: state.copied,
                onCopy: () => unawaited(context.read<InviteCubit>().copyLink()),
                onShare: () => unawaited(_share(context)),
              ),
            ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.overview, required this.name, this.photoUrl});

  final ReferralOverview overview;
  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: Column(
        children: [
          EarnRise(
            order: 0,
            child: SizedBox(
              height: 72,
              width: 72 * 2 - 14,
              child: Stack(
                children: [
                  // As on the iPhone, the dashed circle sits over the edge of the photo.
                  Positioned(
                    left: 0,
                    child: Container(
                      width: 72,
                      height: 72,
                      foregroundDecoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c.canvas, width: 3),
                      ),
                      child: PersonAvatar(name: name, photoUrl: photoUrl, size: 72),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(color: c.surfaceRaised, shape: BoxShape.circle),
                      child: CustomPaint(
                        painter: _DashedRing(c.textTertiary),
                        child: Center(child: FliqIcon('plus', size: 24, color: c.textSecondary)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          EarnRise(
            order: 1,
            child: Column(
              children: [
                Text(
                  'Earn ${Points.label(overview.inviterPoints)} for every friend',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'They get ${Points.label(overview.friendPoints)} too, once they send or cash out '
                  '${ReferralOverview.whole(overview.qualifyUsd)}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedRing extends CustomPainter {
  _DashedRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Rect.fromLTWH(0.75, 0.75, size.width - 1.5, size.height - 1.5);
    final dashes = (3.14159 * rect.width / 10).round();
    final sweep = 2 * 3.14159 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep / 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => old.color != color;
}

class _Steps extends StatelessWidget {
  const _Steps({required this.overview});

  final ReferralOverview overview;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 22,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        _step(context, 1, 'Share your link', 'By chat, text or anywhere else.'),
        _step(context, 2, 'Your friend joins with it', 'Their code is filled in when they sign up.'),
        _step(
          context,
          3,
          'You both get points',
          'When they move ${ReferralOverview.whole(overview.qualifyUsd)} in their first ${overview.windowDays} days. '
              'Points double on fliq Plus.',
          isLast: true,
        ),
      ],
    ),
  );

  Widget _step(BuildContext context, int number, String title, String text, {bool isLast = false}) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: isLast
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: c.hairline, width: 0.5)),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.inverse, shape: BoxShape.circle),
            child: Text(
              '$number',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.onInverse),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(text, style: TextStyle(fontSize: 14, color: c.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.overview});

  final ReferralOverview overview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      child: Glass(
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            _figure(c, 'This month', '${Money.grouped(overview.thisMonthPoints)} pts'),
            Container(width: 0.5, height: 36, color: c.hairline),
            _figure(c, 'Your points', Money.grouped(overview.totalPoints)),
            Container(width: 0.5, height: 36, color: c.hairline),
            _figure(c, 'Friends', '${overview.qualified} of ${overview.invited}'),
          ],
        ),
      ),
    );
  }

  Widget _figure(FliqColors c, String label, String value) => Expanded(
    child: Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
            fontFeatures: AppType.tabular,
          ),
        ),
      ],
    ),
  );
}

class _AddCode extends StatelessWidget {
  const _AddCode({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Glass(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              FliqIcon('person.fill', size: 20, color: c.textPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Did a friend invite you?',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Add their code in your first week and you both get points.',
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FliqIcon('chevron.right', size: 16, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _InvitedBy extends StatelessWidget {
  const _InvitedBy({required this.inviter});

  final ReferralPerson inviter;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 22,
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        PersonAvatar(name: inviter.shownName, photoUrl: inviter.photoUrl, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${inviter.shownName} invited you',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
          ),
        ),
      ],
    ),
  );
}

class _Friends extends StatelessWidget {
  const _Friends({required this.overview});

  final ReferralOverview overview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (overview.friends.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(
              'No friends yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
            ),
            const SizedBox(height: 6),
            Text('Share your link and they show up here.', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
          child: Text(
            'FRIENDS',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.7, color: c.textSecondary),
          ),
        ),
        const SizedBox(height: 4),
        for (final friend in overview.friends)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Row(
              children: [
                PersonAvatar(name: friend.person.shownName, photoUrl: friend.person.photoUrl, size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        friend.person.shownName,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        friend.statusLine(overview.qualifyUsd),
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (friend.status == ReferralStatus.paid) ...[
                  const SizedBox(width: 8),
                  Text(
                    '+${friend.points} pts',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.confirmed,
                      fontFeatures: AppType.tabular,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// The invite link to copy, and Share, in one glass capsule at the foot of the screen.
class _LinkBar extends StatelessWidget {
  const _LinkBar({required this.link, required this.copied, required this.onCopy, required this.onShare});

  final String link;
  final bool copied;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Copy invite link',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCopy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFamily: AppType.family,
                        color: copied ? c.confirmed : c.textSecondary,
                      ),
                      child: Text(copied ? 'Copied' : 'Invite link'),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            link,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 6),
                        FliqIcon('doc.on.doc', size: 14, color: c.textTertiary),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Pressable(
            scale: 0.96,
            onTap: onShare,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              decoration: ShapeDecoration(color: c.inverse, shape: const StadiumBorder()),
              child: Text(
                'Share',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.onInverse),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 48),
    child: Column(
      children: [
        EarnPlaceholder(width: 150, height: 72, radius: 36),
        SizedBox(height: 14),
        EarnPlaceholder(width: 260, height: 34, radius: 10),
        SizedBox(height: 36),
        EarnPlaceholder(height: 160, radius: 22),
      ],
    ),
  );
}
