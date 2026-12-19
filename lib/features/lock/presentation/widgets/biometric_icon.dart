import '../../domain/services/biometrics.dart';

/// The iPhone's icon for the phone's own lock.
String biometricIcon(BiometricKind kind) => switch (kind) {
  BiometricKind.face => 'faceid',
  BiometricKind.fingerprint || BiometricKind.other => 'touchid',
};
