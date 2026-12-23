import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../domain/repositories/profile_repository.dart';

/// Tapping your photo in Settings: your avatar as others see it, your initial as the alternative, your fliq name,
/// and one button to add or change the photo. The bin removes the photo and goes back to the initial. As on the
/// iPhone, the photo button is off while this build has nowhere to upload photos to.
class EditAvatarSheet extends StatefulWidget {
  const EditAvatarSheet({super.key, this.profile, this.uploads = false});

  final ProfileRepository? profile;

  /// Whether this build can upload a photo. Off until Android has a photo store, like an iPhone build without one.
  final bool uploads;

  static Future<void> show(BuildContext context) {
    final session = context.read<SessionCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: context.colors.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => BlocProvider.value(
        value: session,
        child: const FractionallySizedBox(heightFactor: 0.5, child: EditAvatarSheet()),
      ),
    );
  }

  @override
  State<EditAvatarSheet> createState() => _EditAvatarSheetState();
}

class _EditAvatarSheetState extends State<EditAvatarSheet> {
  bool _working = false;
  bool _failed = false;

  Future<void> _remove() async {
    if (_working) return;
    final session = context.read<SessionCubit>();
    setState(() {
      _working = true;
      _failed = false;
    });
    final removed = await (widget.profile ?? getIt<ProfileRepository>()).removePhoto();
    if (!mounted) return;
    setState(() {
      _working = false;
      _failed = removed is Err;
    });
    if (removed case Ok(:final value)) session.signedIn(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    final name = user?.displayName ?? user?.fliqName ?? 'f';
    final photo = user?.photoUrl;
    final canPick = widget.uploads && !_working;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  'Edit avatar',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: c.textPrimary),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Pressable(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Glass.circle(
                      size: 44,
                      child: FliqIcon('xmark', size: 18, color: c.textPrimary, semanticLabel: 'Close'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 36),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 120,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PersonAvatar(name: name, photoUrl: photo, size: 120),
                    if (_working)
                      Container(
                        decoration: const BoxDecoration(color: Color(0x80000000), shape: BoxShape.circle),
                        child: Center(
                          child: SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: c.textPrimary),
                          ),
                        ),
                      ),
                    if (photo != null)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Semantics(
                          button: true,
                          label: 'Remove photo',
                          excludeSemantics: true,
                          child: Pressable(
                            onTap: () => unawaited(_remove()),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: c.surfaceRaised,
                                shape: BoxShape.circle,
                                border: Border.all(color: c.surface, width: 2),
                              ),
                              child: Center(child: FliqIcon('trash', size: 16, color: c.textPrimary)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (photo != null) ...[
                const SizedBox(width: 18),
                Semantics(
                  button: true,
                  label: 'Use your initial instead',
                  excludeSemantics: true,
                  child: Pressable(
                    onTap: () => unawaited(_remove()),
                    child: Opacity(opacity: 0.85, child: PersonAvatar(name: name, size: 56)),
                  ),
                ),
              ],
            ],
          ),
          if (user?.fliqName case final handle?) ...[
            const SizedBox(height: 20),
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                shape: StadiumBorder(side: BorderSide(color: c.hairline)),
              ),
              child: Text(
                '@$handle',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.textPrimary),
              ),
            ),
          ],
          if (_failed) ...[
            const SizedBox(height: 12),
            Text("That didn't save. Try again.", style: TextStyle(fontSize: 14, color: c.warning)),
          ],
          const Spacer(),
          Opacity(
            opacity: canPick ? 1 : 0.4,
            child: Container(
              height: 56,
              decoration: ShapeDecoration(color: c.field, shape: const StadiumBorder()),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FliqIcon('photo', size: 20, color: c.textPrimary),
                  const SizedBox(width: 10),
                  Text(
                    photo == null ? 'Add photo' : 'Change photo',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
