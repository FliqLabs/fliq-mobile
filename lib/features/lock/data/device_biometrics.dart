import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../domain/services/biometrics.dart';

/// Android's BiometricPrompt, through local_auth. Any refusal, cancel or missing hardware reads as "not approved".
final class DeviceBiometrics implements Biometrics {
  DeviceBiometrics([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.canCheckBiometrics && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> canAuthenticate() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  @override
  Future<BiometricKind> kind() async {
    try {
      final enrolled = await _auth.getAvailableBiometrics();
      if (enrolled.contains(BiometricType.fingerprint)) return BiometricKind.fingerprint;
      if (enrolled.contains(BiometricType.face)) return BiometricKind.face;
      return enrolled.contains(BiometricType.strong) || enrolled.contains(BiometricType.weak)
          ? BiometricKind.fingerprint
          : BiometricKind.other;
    } on Object {
      return BiometricKind.other;
    }
  }

  @override
  Future<bool> authenticate(String reason, {required bool allowDeviceCredential}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: !allowDeviceCredential,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
