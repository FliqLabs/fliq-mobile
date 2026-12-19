import '../../../../core/network/api_client.dart';
import '../../domain/entities/passkey.dart';

final class RecoveryRemoteDataSource {
  const RecoveryRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<Passkey>> passkeys() async {
    final json = await _api.get('/passkeys');
    return [for (final item in (json['items'] as List<dynamic>).cast<Json>()) _passkey(item)];
  }

  static Passkey _passkey(Json json) => Passkey(
    id: json['passkey_id'] as String,
    transports: (json['transports'] as List<dynamic>? ?? const []).cast<String>(),
    createdAt: DateTime.parse(json['created_at'] as String),
    lastUsedAt: switch (json['last_used_at']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
  );
}
