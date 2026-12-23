import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/identity/domain/entities/identity_words.dart';
import 'package:fliq/features/identity/domain/entities/kyc.dart';
import 'package:fliq/features/identity/presentation/widgets/identity_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/inter_font.dart';

void main() {
  setUpAll(loadInter);

  test('a send the partner holds for identity says where to confirm it', () {
    const needed = ServerFailure('Add your details', status: 422, code: 'kyc_required');
    const other = ServerFailure('Try again', status: 500);

    expect(IdentityWords.isNeeded(needed), isTrue);
    expect(IdentityWords.message(needed), IdentityWords.neededFirst);
    expect(IdentityWords.message(other), 'Try again');
    expect(IdentityWords.isNeeded(const OfflineFailure()), isFalse);
  });

  test('identity needs a first and a last name and eleven digits', () {
    final ada = Kyc(
      firstName: 'Ada ',
      lastName: ' Obi',
      birthDate: DateTime(1990),
      document: IdDocument.nin,
      number: '00000000000',
    );
    expect(ada.isComplete, isTrue);
    expect(ada.fullName, 'Ada Obi');
    expect(ada.copyWith(lastName: ' ').isComplete, isFalse);
    expect(ada.copyWith(number: '0000').isComplete, isFalse);
    expect(KycStatus.read('done'), KycStatus.done);
    expect(KycStatus.read('required'), KycStatus.required);
  });

  testWidgets('the fields read as the iPhone: two names, date of birth, BVN or NIN with its hint', (tester) async {
    var identity = Kyc.blank(DateTime(2026, 12, 24));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => IdentityFields(
              identity: identity,
              onChanged: (next) => setState(() => identity = next),
            ),
          ),
        ),
      ),
    );

    for (final label in ['First name', 'Last name', 'Date of birth', 'BVN', 'NIN']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Dec 24, 2001'), findsOneWidget);
    expect(find.text(IdentityFields.hint(IdDocument.bvn)), findsOneWidget);

    await tester.tap(find.text('NIN'));
    await tester.pump();
    expect(identity.document, IdDocument.nin);
    expect(find.text(IdentityFields.hint(IdDocument.nin)), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('identity.number')), '12345678901234');
    await tester.pump();
    expect(identity.number, '12345678901');
  });
}
