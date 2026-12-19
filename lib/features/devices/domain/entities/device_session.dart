import 'package:equatable/equatable.dart';

/// A phone or browser signed in to the account, from `GET /sessions`. The current one comes first.
final class DeviceSession extends Equatable {
  const DeviceSession({
    required this.id,
    required this.device,
    required this.current,
    required this.createdAt,
    required this.lastActiveAt,
  });

  final String id;
  final String device;
  final bool current;
  final DateTime createdAt;
  final DateTime lastActiveAt;

  @override
  List<Object?> get props => [id, device, current, createdAt, lastActiveAt];
}
