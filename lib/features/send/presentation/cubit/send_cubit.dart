import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../domain/entities/fliq_person.dart';
import '../../domain/entities/institution.dart';
import '../../domain/entities/saved_bank.dart';
import '../../domain/entities/saved_wallet.dart';
import '../../domain/entities/send_target.dart';
import '../../domain/entities/verified_account.dart';
import '../../domain/repositories/people_repository.dart';
import '../../domain/repositories/recipients_repository.dart';
import '../../domain/repositories/wallet_book_repository.dart';
import '../../domain/services/bank_finder.dart';

enum BankSearch { idle, searching, found, notFound }

final class SendState extends Equatable {
  const SendState({
    this.query = '',
    this.banks = const [],
    this.wallets = const [],
    this.recentPeople = const [],
    this.foundPeople = const [],
    this.isLookingForPeople = false,
    this.bankSearch = BankSearch.idle,
    this.foundAccount,
    this.isSaving = false,
    this.error,
  });

  final String query;
  final List<SavedBank> banks;

  /// Wallets the user named, most recently sent to first.
  final List<SavedWallet> wallets;
  final List<FliqPerson> recentPeople;
  final List<FliqPerson> foundPeople;
  final bool isLookingForPeople;
  final BankSearch bankSearch;
  final VerifiedAccount? foundAccount;
  final bool isSaving;
  final String? error;

  SendTarget get target => SendTarget.read(query);

  SavedBank? get ownBank => banks.where((bank) => bank.isOwn).firstOrNull;

  List<SavedBank> get otherBanks => banks.where((bank) => !bank.isOwn).toList();

  List<SavedBank> get matchingBanks => banks.where((bank) => bank.matches(query.trim())).toList();

  List<SavedWallet> get matchingWallets => wallets.where((wallet) => wallet.matches(query.trim())).toList();

  List<FliqPerson> get matchingPeople {
    final typed = query.trim();
    if (typed.replaceFirst('@', '').isEmpty) return const [];
    final recent = recentPeople.where((person) => person.matches(typed));
    final handles = recent.map((person) => person.handle).toSet();
    return [...recent, ...foundPeople.where((person) => !handles.contains(person.handle))];
  }

  SendState copyWith({
    String? query,
    List<SavedBank>? banks,
    List<SavedWallet>? wallets,
    List<FliqPerson>? recentPeople,
    List<FliqPerson>? foundPeople,
    bool? isLookingForPeople,
    BankSearch? bankSearch,
    VerifiedAccount? Function()? foundAccount,
    bool? isSaving,
    String? error,
  }) => SendState(
    query: query ?? this.query,
    banks: banks ?? this.banks,
    wallets: wallets ?? this.wallets,
    recentPeople: recentPeople ?? this.recentPeople,
    foundPeople: foundPeople ?? this.foundPeople,
    isLookingForPeople: isLookingForPeople ?? this.isLookingForPeople,
    bankSearch: bankSearch ?? this.bankSearch,
    foundAccount: foundAccount == null ? this.foundAccount : foundAccount(),
    isSaving: isSaving ?? this.isSaving,
    error: error,
  );

  @override
  List<Object?> get props => [
    query,
    banks,
    wallets,
    recentPeople,
    foundPeople,
    isLookingForPeople,
    bankSearch,
    foundAccount,
    isSaving,
    error,
  ];
}

final class SendCubit extends Cubit<SendState> {
  SendCubit({
    required this._recipients,
    required this._people,
    required this._finder,
    this._wallets,
    this.debounce = const Duration(milliseconds: 250),
  }) : super(const SendState());

  final RecipientsRepository _recipients;
  final PeopleRepository _people;
  final BankFinder _finder;
  final WalletBookRepository? _wallets;
  final Duration debounce;
  List<Institution> _institutions = const [];
  int _search = 0;

  Future<void> load() async {
    final (banks, people, institutions, wallets) = await (
      _recipients.savedBanks(),
      _people.recent(),
      _recipients.institutions(),
      _wallets?.saved() ?? Future<Result<List<SavedWallet>>>.value(const Ok(<SavedWallet>[])),
    ).wait;
    _institutions = institutions.fold((_) => const [], (list) => list);
    emit(
      state.copyWith(
        banks: banks.fold((_) => state.banks, (list) => list),
        recentPeople: people.fold((_) => state.recentPeople, (list) => list),
        wallets: wallets.fold((_) => state.wallets, (list) => list),
      ),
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

  Future<void> queryChanged(String query) async {
    final search = ++_search;
    emit(
      state.copyWith(
        query: query,
        foundPeople: const [],
        isLookingForPeople: false,
        bankSearch: BankSearch.idle,
        foundAccount: () => null,
      ),
    );
    switch (state.target) {
      case PersonTarget(:final handle):
        await _findPeople(handle, search);
      case BankNumberTarget(:final number):
        await _findBank(number, search);
      case EmptyTarget() || PartNumberTarget() || WalletTarget() || UnknownTarget():
        return;
    }
  }

  Future<BankPayee?> payeeFor(VerifiedAccount account) async {
    emit(state.copyWith(isSaving: true));
    final saved = await _recipients.save(account);
    return saved.fold(
      (failure) {
        emit(state.copyWith(isSaving: false, error: failure.message));
        return null;
      },
      (bank) {
        emit(state.copyWith(isSaving: false, banks: [bank, ...state.banks]));
        return SendPayees.bank(bank);
      },
    );
  }

  Future<void> _findPeople(String handle, int search) async {
    emit(state.copyWith(isLookingForPeople: true));
    await Future<void>.delayed(debounce);
    if (search != _search) return;
    final found = await _people.find(handle);
    final people = found is Ok<List<FliqPerson>> ? found.value : await _exactly(handle);
    if (search != _search) return;
    emit(state.copyWith(foundPeople: people, isLookingForPeople: false));
  }

  Future<List<FliqPerson>> _exactly(String handle) async =>
      (await _people.lookup(handle)).fold((_) => const [], (person) => [person]);

  Future<void> _findBank(String number, int search) async {
    emit(state.copyWith(bankSearch: BankSearch.searching));
    final account = await _finder.find(number, savedCodes: state.banks.map((bank) => bank.bankCode).toList());
    if (search != _search) return;
    if (account == null) return emit(state.copyWith(bankSearch: BankSearch.notFound));
    final logo = _institutions.where((institution) => institution.code == account.bankCode).firstOrNull?.logoKey;
    emit(state.copyWith(bankSearch: BankSearch.found, foundAccount: () => account.withLogo(logo)));
  }
}

abstract final class SendPayees {
  static BankPayee bank(SavedBank bank) => BankPayee(
    recipientId: bank.recipientId,
    accountName: bank.accountName,
    bankName: bank.bankName,
    last4: bank.last4,
    logoKey: bank.logoKey,
    country: bank.country,
  );

  static PersonPayee person(FliqPerson person) =>
      PersonPayee(handle: person.handle, displayName: person.displayName, photoUrl: person.photoUrl);
}
