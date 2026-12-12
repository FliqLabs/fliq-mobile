import 'package:equatable/equatable.dart';

final class Approval extends Equatable {
  const Approval({required this.body, required this.rpId, required this.credentialIds});

  final String body;
  final String rpId;
  final List<String> credentialIds;

  @override
  List<Object?> get props => [body, rpId, credentialIds];
}
