import 'package:equatable/equatable.dart';

enum TopUpState {
  created,
  paidIn,
  delivered,
  refunding,
  refunded,
  expired,
  failed;

  static TopUpState read(String? value) => switch (value) {
    'paid_in' => paidIn,
    'delivered' => delivered,
    'refunding' => refunding,
    'refunded' => refunded,
    'expired' => expired,
    'failed' => failed,
    _ => created,
  };

  bool get isOpen => this == created || this == paidIn || this == refunding;
}

final class BankTopUp extends Equatable {
  const BankTopUp({
    required this.id,
    required this.naira,
    required this.usd,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    required this.payBy,
    this.state = TopUpState.created,
  });

  final String id;
  final String naira;
  final String usd;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final DateTime payBy;
  final TopUpState state;

  @override
  List<Object?> get props => [id, naira, usd, bankName, accountNumber, accountName, payBy, state];
}
