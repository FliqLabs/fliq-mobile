import 'dart:convert';

import 'package:crypto/crypto.dart';

abstract final class Stamp {
  static String challenge(String body) => base64UrlNoPadding(utf8.encode(sha256.convert(utf8.encode(body)).toString()));

  static String encode({
    required String authenticatorData,
    required String clientDataJson,
    required String credentialId,
    required String signature,
  }) => jsonEncode({
    'authenticatorData': _unpadded(authenticatorData),
    'clientDataJson': _unpadded(clientDataJson),
    'credentialId': _unpadded(credentialId),
    'signature': _unpadded(signature),
  });

  static String base64UrlNoPadding(List<int> bytes) => _unpadded(base64Url.encode(bytes));

  static String _unpadded(String value) => value.replaceAll('=', '').replaceAll('+', '-').replaceAll('/', '_');
}
