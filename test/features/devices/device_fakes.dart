import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/features/devices/domain/repositories/devices_repository.dart';
import 'package:fliq/features/devices/domain/services/device_send_key.dart';
import 'package:mocktail/mocktail.dart';

class MockDevices extends Mock implements DevicesRepository {}

class MockStamper extends Mock implements PasskeyStamper {}

/// A Keystore key in memory: [available] says whether the phone can hold one, [onSign] decides each signature.
final class FakeDeviceSendKey implements DeviceSendKey {
  FakeDeviceSendKey({this.available = true});

  static const publicKey = '02aa';

  bool available;
  bool exists = false;
  int forgotten = 0;
  final reasons = <String>[];
  Object? signFailure;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> publicKeyHex() async {
    if (!available) return null;
    exists = true;
    return publicKey;
  }

  @override
  Future<String> sign(String body, {required String reason}) async {
    reasons.add(reason);
    if (signFailure case final failure?) throw failure;
    return '3045';
  }

  @override
  Future<void> forget() async {
    forgotten++;
    exists = false;
  }
}
