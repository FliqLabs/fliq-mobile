import 'package:equatable/equatable.dart';

final class VerifiedAccount extends Equatable {
  const VerifiedAccount({
    required this.bankCode,
    required this.number,
    required this.accountName,
    required this.bankName,
    this.logoKey,
  });

  final String bankCode;
  final String number;
  final String accountName;
  final String bankName;
  final String? logoKey;

  VerifiedAccount withLogo(String? logoKey) => VerifiedAccount(
    bankCode: bankCode,
    number: number,
    accountName: accountName,
    bankName: bankName,
    logoKey: logoKey,
  );

  @override
  List<Object?> get props => [bankCode, number, accountName, bankName, logoKey];
}
