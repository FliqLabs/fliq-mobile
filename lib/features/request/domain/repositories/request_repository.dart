import '../../../../core/error/result.dart';
import '../entities/pay_link.dart';
import '../entities/payment_request.dart';

abstract interface class RequestRepository {
  /// Makes a pay link for [cents]. Retrying with the same [idempotencyKey] never makes a second one.
  Future<Result<PaymentRequest>> create({required int cents, required String note, required String idempotencyKey});

  /// The user's requests, newest first.
  Future<Result<List<PaymentRequest>>> list();

  Future<Result<PaymentRequest>> request(String requestId);

  /// Stops an open request's link taking payments.
  Future<Result<PaymentRequest>> cancel(String requestId);

  /// Someone else's request, as the payer sees it. Needs no session.
  Future<Result<PublicRequest>> public(PayLink link);
}
