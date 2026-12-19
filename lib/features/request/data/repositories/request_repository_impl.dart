import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/pay_link.dart';
import '../../domain/entities/payment_request.dart';
import '../../domain/repositories/request_repository.dart';
import '../datasources/request_remote_data_source.dart';

final class RequestRepositoryImpl implements RequestRepository {
  const RequestRepositoryImpl(this._remote);

  final RequestRemoteDataSource _remote;

  @override
  Future<Result<PaymentRequest>> create({required int cents, required String note, required String idempotencyKey}) =>
      guard(() => _remote.create(cents: cents, note: note, idempotencyKey: idempotencyKey));

  @override
  Future<Result<List<PaymentRequest>>> list() => guard(_remote.list);

  @override
  Future<Result<PaymentRequest>> request(String requestId) => guard(() => _remote.request(requestId));

  @override
  Future<Result<PaymentRequest>> cancel(String requestId) => guard(() => _remote.cancel(requestId));

  @override
  Future<Result<PublicRequest>> public(PayLink link) => guard(() => _remote.public(link));
}
