import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// How fliq looks: follow the phone, or always light, or always dark.
enum Appearance {
  system('System'),
  light('Light'),
  dark('Dark');

  const Appearance(this.label);

  final String label;

  ThemeMode get themeMode => switch (this) {
    Appearance.system => ThemeMode.system,
    Appearance.light => ThemeMode.light,
    Appearance.dark => ThemeMode.dark,
  };

  static Appearance parse(String? value) =>
      Appearance.values.firstWhere((appearance) => appearance.name == value, orElse: () => Appearance.system);
}

/// Where the appearance choice is kept on this phone.
abstract interface class AppearanceStore {
  Future<String?> read();
  Future<void> write(String value);
}

/// Kept next to the lock choices, in the phone's secure storage the app already uses.
final class SecureAppearanceStore implements AppearanceStore {
  SecureAppearanceStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'fliq.appearance';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> write(String value) async {
    try {
      await _storage.write(key: _key, value: value);
    } on Exception {
      return;
    }
  }
}

final class MemoryAppearanceStore implements AppearanceStore {
  MemoryAppearanceStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;
}

class AppearanceCubit extends Cubit<Appearance> {
  AppearanceCubit(this._store) : super(Appearance.system);

  final AppearanceStore _store;

  /// Read before the first frame, so fliq opens in the chosen look without a flash.
  Future<void> load() async => emit(Appearance.parse(await _store.read()));

  /// Applies at once and is remembered for next time.
  Future<void> choose(Appearance appearance) async {
    if (appearance == state) return;
    emit(appearance);
    await _store.write(appearance.name);
  }
}
