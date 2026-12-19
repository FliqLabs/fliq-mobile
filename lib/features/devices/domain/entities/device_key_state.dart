import 'package:equatable/equatable.dart';

import '../../../../core/passkey/approval.dart';

/// `POST /money/device-keys`: pending with the request the passkey approves once, or active.
final class DeviceKeyState extends Equatable {
  const DeviceKeyState({required this.id, required this.state, this.approval});

  final String id;
  final String state;
  final Approval? approval;

  bool get isActive => state == 'active';

  @override
  List<Object?> get props => [id, state, approval];
}
