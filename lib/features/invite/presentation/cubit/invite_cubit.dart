import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/referral.dart';
import '../../domain/repositories/referral_repository.dart';

final class InviteState extends Equatable {
  const InviteState({this.overview, this.failed = false, this.copied = false});

  final ReferralOverview? overview;

  /// Only a first load that fails says so; later ones keep the last figures on screen.
  final bool failed;
  final bool copied;

  InviteState copyWith({ReferralOverview? overview, bool? failed, bool? copied}) =>
      InviteState(overview: overview ?? this.overview, failed: failed ?? this.failed, copied: copied ?? this.copied);

  @override
  List<Object?> get props => [overview, failed, copied];
}

/// The Invite screen: the user's link, what it has earned, and the friends who joined with it.
final class InviteCubit extends Cubit<InviteState> {
  InviteCubit(this._referrals, {this.copiedFor = const Duration(milliseconds: 1600)}) : super(const InviteState());

  final ReferralRepository _referrals;
  final Duration copiedFor;
  Timer? _copied;

  Future<void> load() async {
    final result = await _referrals.overview();
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(overview: value, failed: false));
      case Err():
        emit(state.copyWith(failed: state.overview == null));
    }
  }

  /// What goes in the share sheet: the link with a line that says what the friend gets.
  String get shareMessage {
    final overview = state.overview;
    if (overview == null) return 'Join me on fliq.';
    return 'Join me on fliq, one dollar account for everything. Use my link and you start with '
        '${Points.label(overview.friendPoints)}.';
  }

  Future<void> copyLink() async {
    final link = state.overview?.link;
    if (link == null) return;
    await Clipboard.setData(ClipboardData(text: link));
    if (isClosed) return;
    emit(state.copyWith(copied: true));
    _copied?.cancel();
    _copied = Timer(copiedFor, () {
      if (!isClosed) emit(state.copyWith(copied: false));
    });
  }

  @override
  Future<void> close() {
    _copied?.cancel();
    return super.close();
  }
}
