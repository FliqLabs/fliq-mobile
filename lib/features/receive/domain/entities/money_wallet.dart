import 'package:equatable/equatable.dart';

final class MoneyWallet extends Equatable {
  const MoneyWallet({required this.address, required this.balance, required this.canReceive});

  final String address;
  final String balance;
  final bool canReceive;

  @override
  List<Object?> get props => [address, balance, canReceive];
}
