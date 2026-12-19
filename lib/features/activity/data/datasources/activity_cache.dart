import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/activity_item.dart';
import '../models/activity_model.dart';

/// The last history this phone read, shown at launch while the live one loads, as the iPhone does.
abstract interface class ActivityCache {
  Future<List<ActivityItem>?> read();
  Future<void> save(List<ActivityItem> items);
  Future<void> clear();
}

/// Kept in the phone's secure storage: it is the person's money history.
final class SecureActivityCache implements ActivityCache {
  SecureActivityCache([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'fliq.activity';
  final FlutterSecureStorage _storage;

  @override
  Future<List<ActivityItem>?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      return (jsonDecode(raw) as List<dynamic>).cast<Json>().map(ActivityModel.item).toList();
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(List<ActivityItem> items) async {
    try {
      await _storage.write(key: _key, value: jsonEncode(items.map(ActivityModel.toJson).toList()));
    } on Object {
      return;
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object {
      return;
    }
  }
}

final class MemoryActivityCache implements ActivityCache {
  MemoryActivityCache([this._items]);

  List<ActivityItem>? _items;

  @override
  Future<List<ActivityItem>?> read() async => _items;

  @override
  Future<void> save(List<ActivityItem> items) async => _items = items;

  @override
  Future<void> clear() async => _items = null;
}
