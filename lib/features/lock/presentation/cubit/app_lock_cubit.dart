import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/lock_store.dart';
import '../../data/passcode_hasher.dart';
import '../../data/recents_privacy.dart';
import '../../domain/entities/lock_delay.dart';
import '../../domain/entities/passcode_attempt.dart';
import '../../domain/services/biometrics.dart';

final class AppLockState extends Equatable {
  const AppLockState({
    this.loaded = false,
    this.asked = false,
    this.usesBiometrics = false,
    this.hasPasscode = false,
    this.delay = LockDelay.oneMinute,
    this.isLocked = false,
    this.waitUntil,
    this.biometricsAvailable = false,
    this.canAuthenticate = false,
    this.kind = BiometricKind.fingerprint,
  });

  final bool loaded;

  /// The "Secure fliq" choice was made once (a lock, or "Not now").
  final bool asked;
  final bool usesBiometrics;
  final bool hasPasscode;
  final LockDelay delay;
  final bool isLocked;

  /// After too many wrong passcodes, typing waits until then.
  final DateTime? waitUntil;
  final bool biometricsAvailable;

  /// The phone has any screen lock or biometric at all.
  final bool canAuthenticate;
  final BiometricKind kind;

  bool get isEnabled => usesBiometrics || hasPasscode;

  bool get needsSetup => loaded && !asked;

  AppLockState copyWith({
    bool? loaded,
    bool? asked,
    bool? usesBiometrics,
    bool? hasPasscode,
    LockDelay? delay,
    bool? isLocked,
    DateTime? Function()? waitUntil,
    bool? biometricsAvailable,
    bool? canAuthenticate,
    BiometricKind? kind,
  }) => AppLockState(
    loaded: loaded ?? this.loaded,
    asked: asked ?? this.asked,
    usesBiometrics: usesBiometrics ?? this.usesBiometrics,
    hasPasscode: hasPasscode ?? this.hasPasscode,
    delay: delay ?? this.delay,
    isLocked: isLocked ?? this.isLocked,
    waitUntil: waitUntil == null ? this.waitUntil : waitUntil(),
    biometricsAvailable: biometricsAvailable ?? this.biometricsAvailable,
    canAuthenticate: canAuthenticate ?? this.canAuthenticate,
    kind: kind ?? this.kind,
  );

  @override
  List<Object?> get props => [
    loaded,
    asked,
    usesBiometrics,
    hasPasscode,
    delay,
    isLocked,
    waitUntil,
    biometricsAvailable,
    canAuthenticate,
    kind,
  ];
}

/// Locks fliq behind a fingerprint or a six-digit passcode, on launch and after time in the background, like the
/// iPhone's AppLock. The passcode itself is never stored: only a salted PBKDF2 hash, in secure storage.
final class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit({
    required this._biometrics,
    required this._store,
    this._hasher = const PasscodeHasher(),
    this._privacy = const NoRecentsPrivacy(),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const AppLockState());

  static const passcodeLength = 6;
  static const triesBeforeWait = 5;
  static const firstWait = Duration(seconds: 30);
  static const unlockReason = 'Unlock fliq';

  static final _sixDigits = RegExp(r'^\d{6}$');

  final Biometrics _biometrics;
  final LockStore _store;
  final PasscodeHasher _hasher;
  final RecentsPrivacy _privacy;
  final DateTime Function() _now;

  HashedPasscode? _passcode;
  int _failures = 0;
  DateTime? _backgroundedAt;
  bool _authenticating = false;

  static bool isValid(String digits) => _sixDigits.hasMatch(digits);

  /// The lock's clock, so the lock screen's countdown agrees with it.
  DateTime now() => _now();

  /// Reads the saved choices and locks if a lock is on: the app always opens locked.
  Future<void> load() async {
    final (values, available, canAuthenticate, kind) = await (
      _store.readAll(),
      _biometrics.isAvailable(),
      _biometrics.canAuthenticate(),
      _biometrics.kind(),
    ).wait;
    _passcode = _decode(values[_Key.passcode]);
    _failures = int.tryParse(values[_Key.failures] ?? '') ?? 0;
    final wait = int.tryParse(values[_Key.waitUntil] ?? '');
    final usesBiometrics = values[_Key.biometrics] == 'true';
    final enabled = usesBiometrics || _passcode != null;
    emit(
      state.copyWith(
        loaded: true,
        asked: values[_Key.asked] == 'true',
        usesBiometrics: usesBiometrics,
        hasPasscode: _passcode != null,
        delay: LockDelay.fromSeconds(int.tryParse(values[_Key.delay] ?? '')),
        isLocked: enabled,
        waitUntil: () => wait == null ? null : DateTime.fromMillisecondsSinceEpoch(wait),
        biometricsAvailable: available,
        canAuthenticate: canAuthenticate,
        kind: kind,
      ),
    );
    unawaited(_privacy.hide(hidden: enabled));
  }

  // Lifecycle

  /// The app left the screen. The phone's own unlock prompt is ignored: it hides fliq for a moment, and coming back
  /// from it must never lock again.
  void movedToBackground() {
    if (_authenticating) return;
    _backgroundedAt = _now();
  }

  void cameToForeground() {
    final at = _backgroundedAt;
    _backgroundedAt = null;
    if (!state.isEnabled || state.isLocked || at == null) return;
    if (_now().difference(at) >= state.delay.duration) emit(state.copyWith(isLocked: true));
  }

  /// Signing out leaves the lock's choices, but nothing stays locked for the sign-in screen.
  void signedOut() {
    _backgroundedAt = null;
    if (state.isLocked) emit(state.copyWith(isLocked: false));
  }

  void unlock() {
    _failures = 0;
    unawaited(_store.delete(_Key.failures));
    unawaited(_store.delete(_Key.waitUntil));
    emit(state.copyWith(isLocked: false, waitUntil: () => null));
  }

  /// Fingerprint, or with no app passcode to fall back on, the phone's screen lock.
  Future<bool> unlockWithBiometrics() async {
    final approved = await _ask(allowDeviceCredential: !state.hasPasscode);
    if (approved) unlock();
    return approved;
  }

  // Setup

  /// Turning it on asks for the fingerprint first, so nobody locks themselves out with one that fails.
  Future<bool> useBiometrics(bool on) async {
    if (on && !await _ask(allowDeviceCredential: false)) return false;
    await _store.write(_Key.biometrics, '$on');
    await _markAsked();
    emit(state.copyWith(usesBiometrics: on));
    _syncPrivacy();
    return true;
  }

  Future<void> setPasscode(String digits) async {
    if (!isValid(digits)) return;
    final hashed = await _hasher.hash(digits);
    _passcode = hashed;
    await _store.write(_Key.passcode, hashed.encode());
    await _markAsked();
    emit(state.copyWith(hasPasscode: true));
    _syncPrivacy();
  }

  Future<void> removePasscode() async {
    _passcode = null;
    await _store.delete(_Key.passcode);
    emit(state.copyWith(hasPasscode: false));
    _syncPrivacy();
  }

  Future<void> skip() => _markAsked();

  Future<void> setDelay(LockDelay delay) async {
    await _store.write(_Key.delay, '${delay.duration.inSeconds}');
    emit(state.copyWith(delay: delay));
  }

  /// Forgetting the passcode signs out; signing back in with the passkey loses nothing.
  Future<void> reset() async {
    _passcode = null;
    _failures = 0;
    _backgroundedAt = null;
    await Future.wait(_Key.all.map(_store.delete));
    emit(
      AppLockState(
        loaded: true,
        biometricsAvailable: state.biometricsAvailable,
        canAuthenticate: state.canAuthenticate,
        kind: state.kind,
      ),
    );
    _syncPrivacy();
  }

  /// Checks the phone again, for when a fingerprint was added or removed in Android settings.
  Future<void> refreshBiometrics() async {
    final (available, canAuthenticate, kind) = await (
      _biometrics.isAvailable(),
      _biometrics.canAuthenticate(),
      _biometrics.kind(),
    ).wait;
    emit(state.copyWith(biometricsAvailable: available, canAuthenticate: canAuthenticate, kind: kind));
  }

  // Passcode

  Future<PasscodeAttempt> check(String digits) async {
    final until = state.waitUntil;
    if (until != null && until.isAfter(_now())) return PasscodeWait(until);
    final stored = _passcode;
    if (stored != null && isValid(digits) && await _hasher.matches(digits, stored)) {
      unlock();
      return const PasscodeUnlocked();
    }
    _failures += 1;
    unawaited(_store.write(_Key.failures, '$_failures'));
    if (_failures < triesBeforeWait) return PasscodeWrong(triesBeforeWait - _failures);
    final rounds = _failures - triesBeforeWait;
    final wait = _now().add(firstWait * pow(2, rounds).toInt());
    unawaited(_store.write(_Key.waitUntil, '${wait.millisecondsSinceEpoch}'));
    emit(state.copyWith(waitUntil: () => wait));
    return PasscodeWait(wait);
  }

  Future<bool> _ask({required bool allowDeviceCredential}) async {
    _authenticating = true;
    try {
      return await _biometrics.authenticate(unlockReason, allowDeviceCredential: allowDeviceCredential);
    } finally {
      _authenticating = false;
    }
  }

  Future<void> _markAsked() async {
    await _store.write(_Key.asked, 'true');
    if (!state.asked) emit(state.copyWith(asked: true));
  }

  void _syncPrivacy() => unawaited(_privacy.hide(hidden: state.isEnabled));

  static HashedPasscode? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return HashedPasscode.decode(raw);
    } on Object {
      return null;
    }
  }
}

abstract final class _Key {
  static const asked = 'asked';
  static const biometrics = 'biometrics';
  static const delay = 'delay';
  static const failures = 'failures';
  static const waitUntil = 'waitUntil';
  static const passcode = 'passcode';

  static const all = [asked, biometrics, delay, failures, waitUntil, passcode];
}
