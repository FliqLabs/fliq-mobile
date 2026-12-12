import 'dart:convert';

import 'package:fliq/core/passkey/stamp.dart';
import 'package:fliq/features/pay/domain/entities/dollar_amount.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the challenge is the hex SHA-256 of the body, as text, in base64url', () {
    expect(
      Stamp.challenge('{"a":1}'),
      'MDE1YWJkN2Y1Y2M1N2EyZGQ5NGI3NTkwZjA0YWQ4MDg0MjczOTA1ZWUzM2VjNWNlYmVhZTYyMjc2YTk3Zjg2Mg',
    );
  });

  test('the stamp carries the four WebAuthn fields without padding', () {
    final stamp = jsonDecode(
      Stamp.encode(authenticatorData: 'YQ==', clientDataJson: 'Yg', credentialId: 'a+b/', signature: 'c'),
    );

    expect(stamp, {'authenticatorData': 'YQ', 'clientDataJson': 'Yg', 'credentialId': 'a-b_', 'signature': 'c'});
  });

  test('typing keeps at most two decimals and a sane size', () {
    expect(DollarAmount.typed('12.5', previous: '12.'), '12.5');
    expect(DollarAmount.typed('12.555', previous: '12.55'), '12.55');
    expect(DollarAmount.typed('.5', previous: ''), '0.5');
    expect(DollarAmount.typed('1,5', previous: '1'), '1.5');
    expect(DollarAmount.typed('abc', previous: '3'), '3');
  });

  test('cents and back', () {
    expect(DollarAmount.cents('12.5'), 1250);
    expect(DollarAmount.cents('7'), 700);
    expect(DollarAmount.cents(''), 0);
    expect(DollarAmount.decimal(1205), '12.05');
  });
}
