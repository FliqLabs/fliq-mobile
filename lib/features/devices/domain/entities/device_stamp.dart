import 'dart:convert';

import '../../../../core/passkey/stamp.dart';

/// Turnkey's X-Stamp for an API key: the public key, the scheme and the DER signature, as JSON in base64url.
/// Keys are in sorted order, the same bytes the iPhone sends.
abstract final class DeviceStamp {
  static String encode({required String publicKeyHex, required String signatureHex}) => Stamp.base64UrlNoPadding(
    utf8.encode(
      jsonEncode({'publicKey': publicKeyHex, 'scheme': 'SIGNATURE_SCHEME_TK_API_P256', 'signature': signatureHex}),
    ),
  );

  /// Only a send that only signs can be approved by this phone's key; anything else keeps the passkey.
  static bool isSignOnly(String body) => body.contains('"ACTIVITY_TYPE_SIGN_TRANSACTION_V2"');
}
