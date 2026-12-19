import 'package:fliq/features/lock/data/lock_store.dart';
import 'package:fliq/features/lock/data/passcode_hasher.dart';
import 'package:fliq/features/lock/domain/entities/lock_delay.dart';
import 'package:fliq/features/lock/domain/entities/passcode_attempt.dart';
import 'package:fliq/features/lock/presentation/cubit/app_lock_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'lock_fakes.dart';

void main() {
  group('launch', () {
    test('a new phone asks once and opens unlocked', () async {
      final lock = lockWith();
      await lock.load();

      expect(lock.state.loaded, isTrue);
      expect(lock.state.needsSetup, isTrue);
      expect(lock.state.isEnabled, isFalse);
      expect(lock.state.isLocked, isFalse);
      expect(lock.state.delay, LockDelay.oneMinute);
    });

    test('with a lock on, fliq always opens locked', () async {
      final store = MemoryLockStore({'asked': 'true', 'biometrics': 'true'});
      final lock = lockWith(store: store);
      await lock.load();

      expect(lock.state.needsSetup, isFalse);
      expect(lock.state.isLocked, isTrue);
    });

    test('the recents thumbnail is hidden only while a lock is on', () async {
      final privacy = SpyPrivacy();
      final lock = lockWith(privacy: privacy);
      await lock.load();
      await lock.useBiometrics(true);
      await lock.useBiometrics(false);

      expect(privacy.calls, [false, true, false]);
    });
  });

  group('time in the background', () {
    late Clock clock;

    setUp(() => clock = Clock());

    Future<void> away(AppLockCubit lock, Duration time) async {
      lock.movedToBackground();
      clock.advance(time);
      lock.cameToForeground();
    }

    test('under a minute away stays open, a minute or more locks', () async {
      final lock = lockWith(clock: clock, store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}));
      await lock.load();
      lock.unlock();

      await away(lock, const Duration(seconds: 59));
      expect(lock.state.isLocked, isFalse);

      await away(lock, const Duration(minutes: 1));
      expect(lock.state.isLocked, isTrue);
    });

    test('immediately locks on any return, five minutes waits five', () async {
      final lock = lockWith(clock: clock, store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}));
      await lock.load();
      lock.unlock();
      await lock.setDelay(LockDelay.immediately);

      await away(lock, Duration.zero);
      expect(lock.state.isLocked, isTrue);

      lock.unlock();
      await lock.setDelay(LockDelay.fiveMinutes);
      await away(lock, const Duration(minutes: 4, seconds: 59));
      expect(lock.state.isLocked, isFalse);
      await away(lock, const Duration(minutes: 5));
      expect(lock.state.isLocked, isTrue);
    });

    test('without a lock, nothing ever locks', () async {
      final lock = lockWith(clock: clock);
      await lock.load();

      await away(lock, const Duration(hours: 2));
      expect(lock.state.isLocked, isFalse);
    });

    test("the phone's own unlock prompt never counts as leaving", () async {
      final biometrics = biometricsThat(approves: false);
      final lock = lockWith(
        clock: clock,
        biometrics: biometrics,
        store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}),
      );
      await lock.load();
      lock.unlock();
      await lock.setDelay(LockDelay.immediately);
      when(() => biometrics.authenticate(any(), allowDeviceCredential: any(named: 'allowDeviceCredential')))
          .thenAnswer((_) async {
            lock.movedToBackground();
            clock.advance(const Duration(seconds: 20));
            return true;
          });

      await lock.useBiometrics(true);
      lock.cameToForeground();

      expect(lock.state.isLocked, isFalse);
    });

    test('the delay is kept for next time', () async {
      final store = MemoryLockStore();
      final first = lockWith(store: store);
      await first.load();
      await first.setDelay(LockDelay.fiveMinutes);

      final next = lockWith(store: store);
      await next.load();
      expect(next.state.delay, LockDelay.fiveMinutes);
    });
  });

  group('fingerprint', () {
    test('turning it on asks for the fingerprint first, and counts as the choice', () async {
      final biometrics = biometricsThat();
      final lock = lockWith(biometrics: biometrics);
      await lock.load();

      expect(await lock.useBiometrics(true), isTrue);

      verify(() => biometrics.authenticate('Unlock fliq', allowDeviceCredential: false)).called(1);
      expect(lock.state.usesBiometrics, isTrue);
      expect(lock.state.needsSetup, isFalse);
    });

    test('a refused fingerprint leaves the lock off', () async {
      final lock = lockWith(biometrics: biometricsThat(approves: false));
      await lock.load();

      expect(await lock.useBiometrics(true), isFalse);
      expect(lock.state.usesBiometrics, isFalse);
      expect(lock.state.needsSetup, isTrue);
    });

    test('unlocks with the screen lock as fallback when there is no app passcode', () async {
      final biometrics = biometricsThat();
      final lock = lockWith(biometrics: biometrics, store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}));
      await lock.load();

      expect(await lock.unlockWithBiometrics(), isTrue);
      verify(() => biometrics.authenticate(any(), allowDeviceCredential: true)).called(1);
      expect(lock.state.isLocked, isFalse);
    });

    test('with an app passcode, the fallback is the passcode, not the screen lock', () async {
      final biometrics = biometricsThat(approves: false);
      final store = MemoryLockStore({'asked': 'true', 'biometrics': 'true'});
      final lock = lockWith(biometrics: biometrics, store: store);
      await lock.load();
      await lock.setPasscode('123456');

      expect(await lock.unlockWithBiometrics(), isFalse);
      verify(() => biometrics.authenticate(any(), allowDeviceCredential: false)).called(1);
      expect(lock.state.isLocked, isTrue);
    });

    test('a phone without biometrics reports it, so only the passcode is offered', () async {
      final lock = lockWith(biometrics: biometricsThat(available: false));
      await lock.load();

      expect(lock.state.biometricsAvailable, isFalse);
    });
  });

  group('passcode', () {
    test('is stored only as a salted hash', () async {
      final store = MemoryLockStore();
      final lock = lockWith(store: store);
      await lock.load();
      await lock.setPasscode('123456');

      final stored = store.values['passcode']!;
      expect(stored, isNot(contains('123456')));
      expect(HashedPasscode.decode(stored).salt, hasLength(16));
      expect(HashedPasscode.decode(stored).hash, hasLength(32));
      expect(lock.state.hasPasscode, isTrue);
      expect(lock.state.needsSetup, isFalse);
    });

    test('only six digits are accepted', () async {
      final lock = lockWith();
      await lock.load();
      await lock.setPasscode('12345');
      await lock.setPasscode('12345a');

      expect(lock.state.hasPasscode, isFalse);
    });

    test('the right passcode unlocks, a wrong one counts down', () async {
      final store = MemoryLockStore({'asked': 'true'});
      final lock = lockWith(store: store);
      await lock.load();
      await lock.setPasscode('123456');
      final relaunched = lockWith(store: store);
      await relaunched.load();
      expect(relaunched.state.isLocked, isTrue);

      expect(await relaunched.check('000000'), isA<PasscodeWrong>().having((wrong) => wrong.left, 'left', 4));
      expect(await relaunched.check('111111'), isA<PasscodeWrong>().having((wrong) => wrong.left, 'left', 3));
      expect(await relaunched.check('123456'), isA<PasscodeUnlocked>());
      expect(relaunched.state.isLocked, isFalse);
      expect(store.values.containsKey('failures'), isFalse);
    });

    test('five wrong tries wait 30 seconds, then the wait doubles, and survives a relaunch', () async {
      final clock = Clock();
      final store = MemoryLockStore({'asked': 'true'});
      final lock = lockWith(store: store, clock: clock);
      await lock.load();
      await lock.setPasscode('123456');

      for (var i = 0; i < 4; i++) {
        await lock.check('000000');
      }
      final first = await lock.check('000000');
      expect(
        first,
        isA<PasscodeWait>().having((wait) => wait.until, 'until', clock.at.add(const Duration(seconds: 30))),
      );

      // While waiting, even the right passcode is refused.
      expect(await lock.check('123456'), isA<PasscodeWait>());

      clock.advance(const Duration(seconds: 30));
      final second = await lock.check('000000');
      expect(
        second,
        isA<PasscodeWait>().having((wait) => wait.until, 'until', clock.at.add(const Duration(minutes: 1))),
      );

      final relaunched = lockWith(store: store, clock: clock);
      await relaunched.load();
      expect(relaunched.state.waitUntil, clock.at.add(const Duration(minutes: 1)));
      expect(await relaunched.check('123456'), isA<PasscodeWait>());

      clock.advance(const Duration(minutes: 1));
      expect(await relaunched.check('123456'), isA<PasscodeUnlocked>());
      expect(relaunched.state.waitUntil, isNull);
    });

    test('removing it turns the lock off when it was the only lock', () async {
      final lock = lockWith();
      await lock.load();
      await lock.setPasscode('123456');
      await lock.removePasscode();

      expect(lock.state.isEnabled, isFalse);
    });
  });

  test('"Not now" is asked once', () async {
    final store = MemoryLockStore();
    final lock = lockWith(store: store);
    await lock.load();
    await lock.skip();

    final next = lockWith(store: store);
    await next.load();
    expect(next.state.needsSetup, isFalse);
    expect(next.state.isLocked, isFalse);
  });

  test('forgetting the passcode clears every choice', () async {
    final store = MemoryLockStore({'asked': 'true', 'biometrics': 'true', 'delay': '300'});
    final lock = lockWith(store: store);
    await lock.load();
    await lock.setPasscode('123456');

    await lock.reset();

    expect(store.values, isEmpty);
    expect(lock.state.isLocked, isFalse);
    expect(lock.state.isEnabled, isFalse);
    expect(lock.state.needsSetup, isTrue);
    expect(lock.state.delay, LockDelay.oneMinute);
  });

  test('signing out leaves nothing locked for the sign-in screen', () async {
    final lock = lockWith(store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}));
    await lock.load();

    lock.signedOut();

    expect(lock.state.isLocked, isFalse);
    expect(lock.state.usesBiometrics, isTrue);
  });

  test('PBKDF2 matches the published SHA-256 test vector', () {
    // RFC 7914 section 11: PBKDF2-HMAC-SHA256, P="passwd", S="salt", c=1, dkLen=64 (first 32 bytes).
    final key = PasscodeHasher.pbkdf2('passwd'.codeUnits, 'salt'.codeUnits, 1);
    expect(
      key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(),
      '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc',
    );
  });

  test('a stored passcode is checked off the UI isolate, with the rounds it was set with', () async {
    const hasher = PasscodeHasher(rounds: 1000);
    final stored = HashedPasscode.decode((await hasher.hash('123456')).encode());

    expect(stored.rounds, 1000);
    expect(await hasher.matches('123456', stored), isTrue);
    expect(await hasher.matches('654321', stored), isFalse);
    expect(await const PasscodeHasher(rounds: 5).matches('123456', stored), isTrue);
  });
}
