import 'package:fliq/features/request/domain/entities/payment_request.dart';

Map<String, dynamic> requestJson({String state = 'open', Map<String, dynamic>? paid}) => {
  'request_id': 'req_1',
  'code': 'ab12',
  'link': 'https://fliq.cash/pay/ada/ab12',
  'amount': '25',
  'note': 'Dinner',
  'state': state,
  'cash_out_on_arrival': false,
  'created_at': '2026-12-19T12:00:00.000Z',
  'paid': paid,
};

final open = PaymentRequest(
  requestId: 'req_1',
  code: 'ab12',
  link: 'https://fliq.cash/pay/ada/ab12',
  amount: '25',
  note: 'Dinner',
  state: RequestState.open,
  createdAt: DateTime.utc(2026, 12, 19, 12),
);

PaymentRequest paidRequest() => PaymentRequest(
  requestId: 'req_1',
  code: 'ab12',
  link: open.link,
  amount: '25',
  note: 'Dinner',
  state: RequestState.paid,
  createdAt: open.createdAt,
  paid: RequestPayment(
    paidAt: DateTime.utc(2026, 12, 19, 12, 5),
    payer: 'tunde.fliq.near',
    token: 'USDC',
    chain: 'base',
    landed: '24.9',
  ),
);

PaymentRequest cancelledRequest() => PaymentRequest(
  requestId: 'req_1',
  code: 'ab12',
  link: open.link,
  amount: '25',
  note: 'Dinner',
  state: RequestState.cancelled,
  createdAt: open.createdAt,
);
