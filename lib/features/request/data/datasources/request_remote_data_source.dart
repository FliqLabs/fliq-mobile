import '../../../../core/network/api_client.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/pay_link.dart';
import '../../domain/entities/payment_request.dart';

/// `POST /requests`, `GET /requests`, `GET` and `DELETE /requests/{id}`, and the public `GET /pay/{name}/{code}`.
final class RequestRemoteDataSource {
  const RequestRemoteDataSource(this._api);

  final ApiClient _api;

  /// Money is asked for in cents and sent as decimal text, so no double ever touches it. The cash-out switch stays
  /// off: nothing acts on it yet.
  Future<PaymentRequest> create({required int cents, required String note, required String idempotencyKey}) async =>
      read(
        await _api.post(
          '/requests',
          body: {'amount': DollarAmount.decimal(cents), 'note': note, 'cash_out_on_arrival': false},
          headers: {'Idempotency-Key': idempotencyKey},
        ),
      );

  Future<List<PaymentRequest>> list() async {
    final items = (await _api.get('/requests'))['items'] as List<dynamic>;
    return [for (final item in items) read(item as Json)];
  }

  Future<PaymentRequest> request(String requestId) async =>
      read(await _api.get('/requests/${Uri.encodeComponent(requestId)}'));

  Future<PaymentRequest> cancel(String requestId) async =>
      read(await _api.delete('/requests/${Uri.encodeComponent(requestId)}'));

  Future<PublicRequest> public(PayLink link) async => readPublic(
    await _api.get('/pay/${Uri.encodeComponent(link.name)}/${Uri.encodeComponent(link.code)}', auth: false),
  );

  static PaymentRequest read(Json json) {
    final paid = json['paid'] as Json?;
    return PaymentRequest(
      requestId: json['request_id'] as String,
      code: json['code'] as String,
      link: json['link'] as String,
      amount: json['amount'] as String,
      note: json['note'] as String? ?? '',
      state: RequestState.read(json['state'] as String?),
      createdAt: DateTime.parse(json['created_at'] as String),
      paid: paid == null
          ? null
          : RequestPayment(
              paidAt: DateTime.parse(paid['paid_at'] as String),
              payer: paid['payer'] as String?,
              token: paid['token'] as String,
              chain: paid['chain'] as String,
              landed: paid['landed'] as String,
            ),
    );
  }

  static PublicRequest readPublic(Json json) => PublicRequest(
    nearAccount: json['near_account'] as String,
    displayName: json['display_name'] as String?,
    photoUrl: json['photo_url'] as String?,
    amount: json['amount'] as String,
    note: json['note'] as String? ?? '',
    state: json['state'] as String,
  );
}
