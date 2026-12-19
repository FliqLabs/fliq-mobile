import 'dart:math';

import '../../../../core/error/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/deposit_address.dart';
import '../../domain/entities/deposit_source.dart';
import '../../domain/entities/deposit_status.dart';

/// `GET /deposits/sources`, `POST /deposits` and `GET /deposits/{id}`.
final class DepositRemoteDataSource {
  const DepositRemoteDataSource(this._api, {this.retryAfter = const Duration(seconds: 1)});

  final ApiClient _api;
  final Duration retryAfter;

  Future<List<DepositSource>> sources() async {
    final list = (await _api.get('/deposits/sources'))['sources'] as List<dynamic>;
    return [for (final item in list) ?readSource(item as Json)];
  }

  /// Reserving moves no money, so a dropped connection or a server fault is asked once more with the same key, which
  /// hands back the same address. A 409 means that key's address already took a transfer: a new key gets a new one.
  Future<DepositAddress> reserve(DepositSource source) async {
    final body = {'token': source.tokenId, 'chain': source.chainId, 'amount': _quoted(source.minimum), 'to': 'wallet'};
    var key = newKey();
    for (var attempt = 1; ; attempt++) {
      try {
        return readAddress(await _api.post('/deposits', body: body, headers: {'Idempotency-Key': key}), source);
      } on ApiException catch (error) {
        final status = error.status;
        if (attempt > 2) rethrow;
        if (status == 409) {
          key = newKey();
        } else if (status == null || status >= 500) {
          await Future<void>.delayed(retryAfter);
        } else {
          rethrow;
        }
      }
    }
  }

  Future<DepositStatus> status(String depositId) async =>
      readStatus(await _api.get('/deposits/${Uri.encodeComponent(depositId)}'));

  static String _quoted(String minimum) => (double.tryParse(minimum) ?? 0) > 0 ? minimum : '1';

  static String newKey() {
    final random = Random.secure();
    return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
  }

  static DepositSource? readSource(Json json) {
    final group = DepositGroup.read(json['group'] as String);
    if (group == null) return null;
    return DepositSource(
      tokenId: json['token'] as String,
      chainId: json['chain'] as String,
      group: group,
      minimum: json['minimum'] as String,
      etaSeconds: json['eta_seconds'] as int,
      available: json['available'] as bool,
    );
  }

  static DepositAddress readAddress(Json json, DepositSource source) => DepositAddress(
    source: source,
    depositId: json['deposit_id'] as String,
    address: json['address'] as String,
    memo: json['memo'] as String?,
    minimum: json['minimum'] as String,
    fee: json['fee'] as String,
    reservedUntil: DateTime.parse(json['reserved_until'] as String),
    etaSeconds: json['eta_seconds'] as int,
  );

  static DepositStatus readStatus(Json json) => DepositStatus(
    stage: DepositStage.read(json['state'] as String?),
    received: json['received'] as String?,
    landed: json['landed'] as String?,
    seenAt: _date(json['seen_at']),
    bridgingAt: _date(json['bridging_at']),
    reportedUsed: json['used'] as bool? ?? false,
  );

  static DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value) : null;
}
