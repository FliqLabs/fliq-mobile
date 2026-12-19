import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../../../send/domain/repositories/recipients_repository.dart';
import '../../../send/domain/services/bank_finder.dart';

enum OwnAccountSearch { idle, searching, found, notFound }

final class OwnAccountState extends Equatable {
  const OwnAccountState({
    this.number = '',
    this.search = OwnAccountSearch.idle,
    this.verified,
    this.isSaving = false,
    this.isDone = false,
    this.error,
  });

  static const maxLength = 10;

  final String number;
  final OwnAccountSearch search;
  final VerifiedAccount? verified;
  final bool isSaving;
  final bool isDone;
  final String? error;

  bool get canContinue => verified != null && !isSaving;

  OwnAccountState copyWith({
    String? number,
    OwnAccountSearch? search,
    VerifiedAccount? Function()? verified,
    bool? isSaving,
    bool? isDone,
    String? error,
  }) => OwnAccountState(
    number: number ?? this.number,
    search: search ?? this.search,
    verified: verified == null ? this.verified : verified(),
    isSaving: isSaving ?? this.isSaving,
    isDone: isDone ?? this.isDone,
    error: error,
  );

  @override
  List<Object?> get props => [number, search, verified, isSaving, isDone, error];
}

final class OwnAccountCubit extends Cubit<OwnAccountState> {
  OwnAccountCubit({required this._recipients, required this._finder}) : super(const OwnAccountState());

  final RecipientsRepository _recipients;
  final BankFinder _finder;

  Future<void> numberChanged(String text) async {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final number = digits.length > OwnAccountState.maxLength ? digits.substring(0, OwnAccountState.maxLength) : digits;
    if (number == state.number) return;
    emit(state.copyWith(number: number, search: OwnAccountSearch.idle, verified: () => null));
    if (number.length != OwnAccountState.maxLength) return;
    emit(state.copyWith(search: OwnAccountSearch.searching));
    final account = await _finder.find(number);
    if (isClosed || state.number != number) return;
    emit(
      state.copyWith(
        search: account == null ? OwnAccountSearch.notFound : OwnAccountSearch.found,
        verified: () => account,
      ),
    );
  }

  Future<void> save() async {
    final account = state.verified;
    if (account == null || state.isSaving) return;
    emit(state.copyWith(isSaving: true));
    final saved = await _recipients.save(account);
    if (isClosed) return;
    switch (saved) {
      case Err(:final failure):
        emit(state.copyWith(isSaving: false, error: failure.message));
      case Ok(value: final bank):
        await _recipients.markOwn(bank.recipientId, own: true);
        if (!isClosed) emit(state.copyWith(isSaving: false, isDone: true));
    }
  }
}
