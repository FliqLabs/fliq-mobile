import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../../../send/domain/repositories/recipients_repository.dart';
import '../../../send/domain/services/bank_finder.dart';

enum AccountSearch { idle, searching, found, notFound }

final class SettingsState extends Equatable {
  const SettingsState({
    this.banks = const [],
    this.number = '',
    this.search = AccountSearch.idle,
    this.found,
    this.isSaving = false,
    this.error,
  });

  static final _tenDigits = RegExp(r'^\d{10}$');

  final List<SavedBank> banks;
  final String number;
  final AccountSearch search;
  final VerifiedAccount? found;
  final bool isSaving;
  final String? error;

  SavedBank? get ownBank => banks.where((bank) => bank.isOwn).firstOrNull;

  List<SavedBank> get otherBanks => banks.where((bank) => !bank.isOwn).toList();

  bool get isFullNumber => _tenDigits.hasMatch(number);

  SettingsState copyWith({
    List<SavedBank>? banks,
    String? number,
    AccountSearch? search,
    VerifiedAccount? Function()? found,
    bool? isSaving,
    String? error,
  }) => SettingsState(
    banks: banks ?? this.banks,
    number: number ?? this.number,
    search: search ?? this.search,
    found: found == null ? this.found : found(),
    isSaving: isSaving ?? this.isSaving,
    error: error,
  );

  @override
  List<Object?> get props => [banks, number, search, found, isSaving, error];
}

final class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({required this._recipients, required this._finder}) : super(const SettingsState());

  final RecipientsRepository _recipients;
  final BankFinder _finder;

  Future<void> load() async {
    final banks = await _recipients.savedBanks();
    banks.fold(
      (failure) => emit(state.copyWith(error: failure.message)),
      (banks) => emit(state.copyWith(banks: banks)),
    );
  }

  Future<void> makeOwn(SavedBank bank) async {
    if (bank.isOwn) return;
    final before = state.banks;
    final previous = state.ownBank;
    emit(state.copyWith(banks: [for (final saved in before) saved.withOwn(saved.recipientId == bank.recipientId)]));
    final marked = await _recipients.markOwn(bank.recipientId, own: true);
    if (marked case Err(:final failure)) return emit(state.copyWith(banks: before, error: failure.message));
    if (previous != null) await _recipients.markOwn(previous.recipientId, own: false);
  }

  Future<void> remove(SavedBank bank) async {
    final before = state.banks;
    emit(state.copyWith(banks: before.where((saved) => saved.recipientId != bank.recipientId).toList()));
    final removed = await _recipients.remove(bank.recipientId);
    if (removed case Err(:final failure)) emit(state.copyWith(banks: before, error: failure.message));
  }

  /// An account just added on Add account. With no account of your own yet, the first one saved becomes yours.
  Future<void> added(SavedBank bank) async {
    final isFirst = state.ownBank == null;
    emit(state.copyWith(banks: [...state.banks.where((saved) => saved.recipientId != bank.recipientId), bank]));
    if (isFirst) await makeOwn(bank);
  }

  Future<void> numberChanged(String text) async {
    final number = text.replaceAll(RegExp(r'\D'), '');
    emit(state.copyWith(number: number, search: AccountSearch.idle, found: () => null));
    if (!state.isFullNumber) return;
    emit(state.copyWith(search: AccountSearch.searching));
    final account = await _finder.find(number, savedCodes: state.banks.map((bank) => bank.bankCode).toList());
    if (state.number != number) return;
    emit(state.copyWith(search: account == null ? AccountSearch.notFound : AccountSearch.found, found: () => account));
  }

  Future<void> saveFound() async {
    final account = state.found;
    if (account == null || state.isSaving) return;
    emit(state.copyWith(isSaving: true));
    final saved = await _recipients.save(account);
    switch (saved) {
      case Err(:final failure):
        emit(state.copyWith(isSaving: false, error: failure.message));
      case Ok(value: final bank):
        final isFirst = state.ownBank == null;
        emit(
          state.copyWith(
            banks: [...state.banks, bank],
            number: '',
            search: AccountSearch.idle,
            found: () => null,
            isSaving: false,
          ),
        );
        if (isFirst) await makeOwn(bank);
    }
  }
}
