import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../send/domain/entities/fliq_person.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/repositories/people_repository.dart';
import '../../../send/domain/repositories/recipients_repository.dart';

final class RecipientsState extends Equatable {
  const RecipientsState({this.banks = const [], this.people = const []});

  final List<SavedBank> banks;
  final List<FliqPerson> people;

  @override
  List<Object?> get props => [banks, people];
}

/// What Recipients lists: the saved bank accounts and the fliq users this account has paid. Read again every time
/// Recipients starts to show, as the iPhone does, and kept on a failed read.
final class RecipientsCubit extends Cubit<RecipientsState> {
  RecipientsCubit({required this._recipients, required this._people}) : super(const RecipientsState());

  final RecipientsRepository _recipients;
  final PeopleRepository _people;

  Future<void> load() async {
    final (banks, people) = await (_recipients.savedBanks(), _people.recent()).wait;
    if (isClosed) return;
    emit(
      RecipientsState(
        banks: switch (banks) {
          Ok(:final value) => value,
          Err() => state.banks,
        },
        people: switch (people) {
          Ok(:final value) => value,
          Err() => state.people,
        },
      ),
    );
  }
}
