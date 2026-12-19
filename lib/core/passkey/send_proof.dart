import 'package:equatable/equatable.dart';

/// What approves a drafted send: the passkey's stamp, or this phone's own key after the fingerprint or screen lock.
sealed class SendProof extends Equatable {
  const SendProof(this.stamp);

  final String stamp;

  /// The body of `POST /sends/{id}/approve`.
  Map<String, String> get body;

  @override
  List<Object?> get props => [stamp];
}

final class PasskeyProof extends SendProof {
  const PasskeyProof(super.stamp);

  @override
  Map<String, String> get body => {'stamp': stamp};
}

final class DeviceProof extends SendProof {
  const DeviceProof(super.stamp);

  @override
  Map<String, String> get body => {'device_stamp': stamp};
}
