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
  });

  final String recipientId;
  final String accountName;
  final String bankCode;
  final String bankName;
  final String last4;
  final String? logoKey;
  final bool isOwn;

  SavedBank withOwn(bool own) => SavedBank(
    recipientId: recipientId,
    accountName: accountName,
    bankCode: bankCode,
    bankName: bankName,
    last4: last4,
    logoKey: logoKey,
    isOwn: own,
  );

  bool matches(String typed) {
    final query = typed.toLowerCase();
    return accountName.toLowerCase().contains(query) || bankName.toLowerCase().contains(query) || last4.contains(query);
  }

  @override
  List<Object?> get props => [recipientId, accountName, bankCode, bankName, last4, logoKey, isOwn];
}
