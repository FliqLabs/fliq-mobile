import 'package:equatable/equatable.dart';

import '../../../../core/format/money.dart';

enum RequestState {
  open,
  paid,
  cancelled;

  /// Anything the app does not know yet reads as open, so a link is never shown as finished by mistake.
  static RequestState read(String? value) => switch (value) {
    'paid' => paid,
    'cancelled' => cancelled,
    _ => open,
  };
}

/// How a request was paid: from fliq, NEAR or another chain.
final class RequestPayment extends Equatable {
  const RequestPayment({
    required this.paidAt,
    required this.token,
    required this.chain,
    required this.landed,
    this.payer,
  });

  final DateTime paidAt;

  /// The payer's account when they paid from fliq or NEAR, else null.
  final String? payer;
  final String token;
  final String chain;

  /// Dollars that reached the balance, as the API's decimal text.
  final String landed;

  int get landedCents => Money.cents(landed);

  @override
  List<Object?> get props => [paidAt, payer, token, chain, landed];
}

/// Asking to be paid: a link anyone can pay from any chain, from `POST /requests`.
final class PaymentRequest extends Equatable {
  const PaymentRequest({
    required this.requestId,
    required this.code,
    required this.link,
    required this.amount,
    required this.note,
    required this.state,
    required this.createdAt,
    this.paid,
  });

  final String requestId;
  final String code;
  final String link;

  /// US dollars, as the API's decimal text.
  final String amount;
  final String note;
  final RequestState state;
  final DateTime createdAt;
  final RequestPayment? paid;

  int get amountCents => Money.cents(amount);

  bool get isOpen => state == RequestState.open;

  /// The link without its scheme, as the screen prints it.
  String get shortLink => link.replaceFirst(RegExp('^https?://'), '');

  @override
  List<Object?> get props => [requestId, code, link, amount, note, state, createdAt, paid];
}
