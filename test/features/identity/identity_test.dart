import 'package:fliq/core/error/failure.dart';
import 'package:fliq/features/identity/domain/entities/identity_words.dart';
import 'package:fliq/features/identity/domain/entities/kyc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a send the partner holds for identity says where to confirm it', () {
    const needed = ServerFailure('Add your details', status: 422, code: 'kyc_required');
    const other = ServerFailure('Try again', status: 500);

    expect(IdentityWords.isNeeded(needed), isTrue);
    expect(IdentityWords.message(needed), IdentityWords.neededFirst);
    expect(IdentityWords.message(other), 'Try again');
    expect(IdentityWords.isNeeded(const OfflineFailure()), isFalse);
  });

  test('identity needs two names and eleven digits', () {
    expect(
      Kyc(fullName: 'Ada Obi', birthDate: DateTime(1990), document: IdDocument.nin, number: '00000000000').isComplete,
      isTrue,
    );
    expect(
      Kyc(fullName: 'Ada Obi', birthDate: DateTime(1990), document: IdDocument.bvn, number: '0000').isComplete,
      isFalse,
    );
  });
}
