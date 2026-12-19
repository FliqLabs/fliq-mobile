import 'package:equatable/equatable.dart';

final class SavedBank extends Equatable {
  const SavedBank({
    required this.recipientId,
    required this.accountName,
    required this.bankCode,
    required this.bankName,
    required this.last4,
    this.logoKey,
    this.isOwn = false,
    this.country = 'ng',
  });

  final String recipientId;
  final String accountName;
  final String bankCode;
  final String bankName;
  final String last4;
  final String? logoKey;
  final bool isOwn;

  /// Where the account is, as the API's country code, so it is paid in its own currency.
  final String country;

  SavedBank withOwn(bool own) => SavedBank(
    recipientId: recipientId,
    accountName: accountName,
    bankCode: bankCode,
    bankName: bankName,
    last4: last4,
    logoKey: logoKey,
    isOwn: own,
    country: country,
  );

  bool matches(String typed) {
    final query = typed.toLowerCase();
    return accountName.toLowerCase().contains(query) || bankName.toLowerCase().contains(query) || last4.contains(query);
  }

  @override
  List<Object?> get props => [recipientId, accountName, bankCode, bankName, last4, logoKey, isOwn, country];
}
