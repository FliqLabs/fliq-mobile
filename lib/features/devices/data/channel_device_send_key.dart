import 'package:flutter/services.dart';

import '../domain/services/device_send_key.dart';

/// The Keystore key in MainActivity's `DeviceSendKey`, over a method channel.
final class ChannelDeviceSendKey implements DeviceSendKey {
  const ChannelDeviceSendKey([this._channel = const MethodChannel('cash.fliq.app/device-send-key')]);

  final MethodChannel _channel;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<String?> publicKeyHex() async {
    try {
      return await _channel.invokeMethod<String>('publicKey');
    } on Object {
      return null;
    }
  }

  @override
  Future<String> sign(String body, {required String reason}) async {
    try {
      final signature = await _channel.invokeMethod<String>('sign', {'body': body, 'reason': reason});
      if (signature == null) throw const DeviceKeyMissing();
      return signature;
    } on PlatformException catch (error) {
      if (error.code == 'cancelled') throw const DeviceKeyCancelled();
      throw const DeviceKeyMissing();
    } on MissingPluginException {
      throw const DeviceKeyMissing();
    }
  }

  @override
  Future<void> forget() async {
    try {
      await _channel.invokeMethod<void>('forget');
    } on Object {
      // Nothing to delete.
    }
  }
}
