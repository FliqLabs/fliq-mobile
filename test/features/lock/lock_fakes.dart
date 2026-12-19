import 'package:fliq/features/lock/data/lock_store.dart';
import 'package:fliq/features/lock/data/passcode_hasher.dart';
import 'package:fliq/features/lock/data/recents_privacy.dart';
import 'package:fliq/features/lock/domain/services/biometrics.dart';
import 'package:fliq/features/lock/presentation/cubit/app_lock_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockBiometrics extends Mock implements Biometrics {}

final class SpyPrivacy implements RecentsPrivacy {
  final calls = <bool>[];

  @override
  Future<void> hide({required bool hidden}) async => calls.add(hidden);
}

/// A clock the test moves by hand.
final class Clock {
  DateTime at = DateTime(2026, 12, 19, 9);

  DateTime now() => at;

  void advance(Duration by) => at = at.add(by);
}

const quickHasher = PasscodeHasher(rounds: 10, background: false);

MockBiometrics biometricsThat({bool available = true, bool approves = true, bool canAuthenticate = true}) {
  final biometrics = MockBiometrics();
  when(biometrics.isAvailable).thenAnswer((_) async => available);
  when(biometrics.canAuthenticate).thenAnswer((_) async => canAuthenticate);
  when(biometrics.kind).thenAnswer((_) async => BiometricKind.fingerprint);
  when(() => biometrics.authenticate(any(), allowDeviceCredential: any(named: 'allowDeviceCredential')))
      .thenAnswer((_) async => approves);
  return biometrics;
}

AppLockCubit lockWith({
  Biometrics? biometrics,
  LockStore? store,
  Clock? clock,
  RecentsPrivacy privacy = const NoRecentsPrivacy(),
}) => AppLockCubit(
  biometrics: biometrics ?? biometricsThat(),
  store: store ?? MemoryLockStore(),
  hasher: quickHasher,
  privacy: privacy,
  now: (clock ?? Clock()).now,
);
