import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../../core/format/money.dart';
import '../../../home/domain/repositories/balance_repository.dart';

import '../../domain/entities/earn_overview.dart';
import '../../domain/repositories/earn_repository.dart';

final class EarnState extends Equatable {
  const EarnState({this.overview, this.loadedAt, this.failed = false, this.spendableCents});

  final EarnOverview? overview;

  /// When [overview] was read: the live balance climbs from here.
  final DateTime? loadedAt;

  /// Only a first load that fails says so; later ones keep the last figures on screen.
  final bool failed;

  /// Dollars in the fliq balance, free to put in.
  final int? spendableCents;

  bool get isOpen => overview?.isOpen ?? false;

  /// Less than a cent to put in: "Add money to start" opens the ways to add dollars instead.
  bool get hasNothingToAdd => spendableCents != null && spendableCents! < 1;

  @override
  List<Object?> get props => [overview, loadedAt, failed, spendableCents];
}

/// The Earn tab: what is in each lender, what it has earned, and today's rates. Home reads it too, for its Earn card.
final class EarnCubit extends Cubit<EarnState> {
  EarnCubit({required this._earn, required this._balances, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const EarnState());

  final EarnRepository _earn;
  final BalanceRepository _balances;
  final DateTime Function() _now;

  Future<void> load() async {
    final (overview, balance) = await (_earn.overview(), _balances.balance()).wait;
    if (isClosed) return;
    final spendable = switch (balance) {
      Ok(:final value) => Money.wholeCents(value.usd),
      Err() => state.spendableCents,
    };
    switch (overview) {
      case Ok(:final value):
        emit(EarnState(overview: value, loadedAt: _now(), spendableCents: spendable));
      case Err():
        emit(
          EarnState(
            overview: state.overview,
            loadedAt: state.loadedAt,
            failed: state.overview == null,
            spendableCents: spendable,
          ),
        );
    }
  }

  /// The money moves out of the balance and into a lender, or back: both figures change.
  Future<void> moved() => load();

  /// Lenders to pick from: every one to put in, only those holding money to take out.
  List<EarnProduct> choices(EarnDirection direction) {
    final overview = state.overview;
    if (overview == null) return const [];
    return direction == EarnDirection.into ? overview.sorted : overview.withMoney;
  }

  /// Money goes in at the best rate, and comes out of the lender holding the most, unless one was picked.
  EarnProduct? startingProduct(EarnDirection direction, {EarnProduct? picked}) {
    if (picked != null) return picked;
    final list = choices(direction);
    if (list.isEmpty) return null;
    if (direction == EarnDirection.into) return list.first;
    return list.reduce((a, b) => b.balanceCents > a.balanceCents ? b : a);
  }
}
