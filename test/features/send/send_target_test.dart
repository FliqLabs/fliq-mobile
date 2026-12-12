import 'package:fliq/features/send/domain/entities/fliq_handle.dart';
import 'package:fliq/features/send/domain/entities/send_target.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a pasted 10-digit number is a bank account, spaces and dashes aside', () {
    expect(SendTarget.read(' 801-234 5678 '), const BankNumberTarget('8012345678'));
  });

  test('fewer digits are counted, more are unreadable', () {
    expect(SendTarget.read('80123'), const PartNumberTarget(5));
    expect(SendTarget.read('80123456789'), const UnknownTarget());
  });

  test('a fliq name with or without @ or its account suffix is a person', () {
    expect(SendTarget.read('@Ada'), const PersonTarget('ada'));
    expect(SendTarget.read('ada.fliqaccount.near'), const PersonTarget('ada'));
    expect(SendTarget.read('tobi-k'), const PersonTarget('tobi-k'));
  });

  test('empty and nonsense', () {
    expect(SendTarget.read('  '), const EmptyTarget());
    expect(SendTarget.read('hello world'), const UnknownTarget());
    expect(FliqHandle.read('-ada'), isNull);
    expect(FliqHandle.read('a'), isNull);
  });
}
