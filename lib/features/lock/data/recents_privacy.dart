import 'package:flutter/services.dart';

/// Keeps the Android recents thumbnail from showing the app while the lock is on. Android 13 and later blank the
/// thumbnail natively; on older phones the in-app cover is drawn instead.
abstract interface class RecentsPrivacy {
  Future<void> hide({required bool hidden});
}

final class ChannelRecentsPrivacy implements RecentsPrivacy {
  const ChannelRecentsPrivacy([this._channel = const MethodChannel('cash.fliq.app/privacy')]);

  final MethodChannel _channel;

  @override
  Future<void> hide({required bool hidden}) async {
    try {
      await _channel.invokeMethod<void>('hideInRecents', hidden);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}

final class NoRecentsPrivacy implements RecentsPrivacy {
  const NoRecentsPrivacy();

  @override
  Future<void> hide({required bool hidden}) async {}
}
