import 'package:fliq/features/lock/data/device_biometrics.dart';
import 'package:fliq/features/lock/domain/services/biometrics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

class _LocalAuth extends Mock implements LocalAuthentication {}

void main() {
  late _LocalAuth auth;
  late DeviceBiometrics biometrics;

  setUp(() {
    auth = _LocalAuth();
    biometrics = DeviceBiometrics(auth);
  });

  void answers(Future<bool> Function() result) => when(
    () => auth.authenticate(
      localizedReason: any(named: 'localizedReason'),
      biometricOnly: any(named: 'biometricOnly'),
      persistAcrossBackgrounding: any(named: 'persistAcrossBackgrounding'),
    ),
  ).thenAnswer((_) => result());

  test('biometric only unless the screen lock is allowed', () async {
    answers(() async => true);

    expect(await biometrics.authenticate('Unlock fliq', allowDeviceCredential: false), isTrue);
    verify(
      () => auth.authenticate(localizedReason: 'Unlock fliq', biometricOnly: true, persistAcrossBackgrounding: true),
    ).called(1);

    await biometrics.authenticate('Unlock fliq', allowDeviceCredential: true);
    verify(
      () => auth.authenticate(localizedReason: 'Unlock fliq', biometricOnly: false, persistAcrossBackgrounding: true),
    ).called(1);
  });

  test('a cancel, a lockout or a missing sensor reads as not approved', () async {
    answers(() async => throw const LocalAuthException(code: LocalAuthExceptionCode.userCanceled));
    expect(await biometrics.authenticate('Unlock fliq', allowDeviceCredential: false), isFalse);

    answers(() async => throw const LocalAuthException(code: LocalAuthExceptionCode.biometricLockout));
    expect(await biometrics.authenticate('Unlock fliq', allowDeviceCredential: false), isFalse);

    answers(() async => throw PlatformException(code: 'NotAvailable'));
    expect(await biometrics.authenticate('Unlock fliq', allowDeviceCredential: false), isFalse);
  });

  test('available only with a sensor and something enrolled', () async {
    when(() => auth.canCheckBiometrics).thenAnswer((_) async => true);
    when(auth.getAvailableBiometrics).thenAnswer((_) async => []);
    expect(await biometrics.isAvailable(), isFalse);

    when(auth.getAvailableBiometrics).thenAnswer((_) async => [BiometricType.strong]);
    expect(await biometrics.isAvailable(), isTrue);

    when(() => auth.canCheckBiometrics).thenAnswer((_) async => false);
    expect(await biometrics.isAvailable(), isFalse);
  });

  test('names the sensor the phone has', () async {
    when(auth.getAvailableBiometrics).thenAnswer((_) async => [BiometricType.face]);
    expect(await biometrics.kind(), BiometricKind.face);

    when(auth.getAvailableBiometrics).thenAnswer((_) async => [BiometricType.face, BiometricType.fingerprint]);
    expect(await biometrics.kind(), BiometricKind.fingerprint);

    when(auth.getAvailableBiometrics).thenAnswer((_) async => []);
    expect(await biometrics.kind(), BiometricKind.other);
  });

  test('a phone with no screen lock cannot confirm its owner', () async {
    when(auth.isDeviceSupported).thenAnswer((_) async => false);
    expect(await biometrics.canAuthenticate(), isFalse);
  });
}
