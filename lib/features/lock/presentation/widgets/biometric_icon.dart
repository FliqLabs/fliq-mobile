import 'package:flutter/material.dart';

import '../../domain/services/biometrics.dart';

IconData biometricIcon(BiometricKind kind) => switch (kind) {
  BiometricKind.face => Icons.face_retouching_natural,
  BiometricKind.fingerprint || BiometricKind.other => Icons.fingerprint,
};
