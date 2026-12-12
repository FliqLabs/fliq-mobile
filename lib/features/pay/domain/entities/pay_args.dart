import 'package:equatable/equatable.dart';

import 'payee.dart';

final class PayArgs extends Equatable {
  const PayArgs(this.payee, {this.amount});

  final Payee payee;
  final String? amount;

  static PayArgs? from(Object? extra) => switch (extra) {
    final PayArgs args => args,
    final Payee payee => PayArgs(payee),
    _ => null,
  };

  @override
  List<Object?> get props => [payee, amount];
}
