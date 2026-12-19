import 'package:equatable/equatable.dart';

/// A raise or removal of the daily limit that takes effect later.
final class PendingLimit extends Equatable {
  const PendingLimit({required this.limitCents, required this.effectiveAt});

  /// Null means the limit is being removed.
  final int? limitCents;
  final DateTime effectiveAt;

  @override
  List<Object?> get props => [limitCents, effectiveAt];
}

/// The daily limit the person set on their own account, as `GET /me/limits` returns it, in cents.
final class Limits extends Equatable {
  const Limits({required this.limitCents, required this.spentCents, required this.remainingCents, this.pending});

  /// Null means no limit is set.
  final int? limitCents;
  final int spentCents;
  final int? remainingCents;
  final PendingLimit? pending;

  bool get hasLimit => limitCents != null;

  /// How much of the limit is used, from 0 to 1. Zero when there is no limit.
  double get usedFraction {
    final limit = limitCents;
    if (limit == null || limit <= 0) return 0;
    return (spentCents / limit).clamp(0, 1).toDouble();
  }

  /// A higher limit than the one in force waits 24 hours. A first limit or a lower one applies at once.
  bool isRaise(int cents) => limitCents != null && cents > limitCents!;

  @override
  List<Object?> get props => [limitCents, spentCents, remainingCents, pending];
}
