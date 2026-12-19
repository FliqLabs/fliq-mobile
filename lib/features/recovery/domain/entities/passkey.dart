import 'package:equatable/equatable.dart';

/// A passkey on the account, from `GET /passkeys`.
final class Passkey extends Equatable {
  const Passkey({required this.id, required this.transports, required this.createdAt, this.lastUsedAt});

  final String id;
  final List<String> transports;
  final DateTime createdAt;
  final DateTime? lastUsedAt;

  @override
  List<Object?> get props => [id, transports, createdAt, lastUsedAt];
}
