import 'package:fliq/core/format/fliq_handle.dart';
import 'package:fliq/features/auth/data/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the account under the hood becomes the handle people see', () {
    expect(FliqHandle.of('abanum.fliqaccount.near'), 'abanum');
    expect(FliqHandle.of('ada.fliq.near'), 'ada');
    expect(FliqHandle.of('ada'), 'ada');
    expect(FliqHandle.of('c1df22${'0' * 54}f924'), 'c1df22…f924');
    expect(FliqHandle.orNull(null), isNull);
    expect(FliqHandle.orNull(''), isNull);
  });

  test("the signed-in user's fliq name never carries the account suffix", () {
    final user = UserModel.fromJson({'user_id': 'u1', 'near_account': 'abanum.fliqaccount.near'});
    expect(user.fliqName, 'abanum');
    expect(UserModel.fromJson({'user_id': 'u1', 'near_account': null}).fliqName, isNull);
  });
}
