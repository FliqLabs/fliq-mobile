import 'package:equatable/equatable.dart';

sealed class Payee extends Equatable {
  const Payee();

  String get name;
  String get detail;
}

final class PersonPayee extends Payee {
  const PersonPayee({required this.handle, this.displayName, this.photoUrl});

  final String handle;
  final String? displayName;
  final String? photoUrl;

  @override
  String get name => displayName ?? '@$handle';

  @override
  String get detail => '@$handle · instant, no fee';

  @override
  List<Object?> get props => [handle, displayName, photoUrl];
}

final class BankPayee extends Payee {
  const BankPayee({
    required this.recipientId,
    required this.accountName,
    required this.bankName,
    required this.last4,
    this.logoKey,
    this.country = 'ng',
  });

  final String recipientId;
  final String accountName;
  final String bankName;
  final String last4;
  final String? logoKey;

  /// Where the account is, as the API's country code.
  final String country;

  @override
  String get name => accountName;

  @override
  String get detail => '$bankName · $last4';

  @override
  List<Object?> get props => [recipientId, accountName, bankName, last4, logoKey, country];
}
