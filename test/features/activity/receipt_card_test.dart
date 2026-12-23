import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_line.dart';
import 'package:fliq/features/activity/domain/entities/receipt_document.dart';
import 'package:fliq/features/activity/presentation/widgets/receipt_card.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _payout = ActivityItem(
  id: 'act_coo_1',
  refId: 'coo_1',
  kind: ActivityKind.payout,
  status: 'paid',
  at: DateTime(2026, 12, 12, 9, 30),
  partyName: 'TUNDE BELLO',
  institution: '058',
  last4: '1234',
  usd: '45.00',
  localAmount: '68816.00',
  localCurrency: 'NGN',
  provider: 'paycrest',
);

final _transfer = ActivityItem(
  id: 'act_t',
  refId: 'tr_01jbd9a2c4e6x7y8z9',
  kind: ActivityKind.transferOut,
  status: 'sent',
  at: DateTime(2026, 12, 23, 14, 5),
  partyName: 'Dapper',
  nearAccount: 'dapper.fliqaccount.near',
  usd: '1000.00',
  txHash: 'HASH1',
);

void main() {
  group('the card says what happened', () {
    test('a cash-out names the bank, with the dollars it came from instead of a fee', () {
      final line = ActivityLine.of(
        _payout,
        institutions: const {'058': Institution(code: '058', name: 'GTBank', logoKey: 'gtbank')},
      );
      final document = ReceiptDocument.of(line);

      expect(document.headline, 'Cashed out to GTBank');
      expect(document.headlineBank, 'GTBank');
      expect(document.bankLogoKey, 'gtbank');
      expect(document.kindTitle, 'Cash out');
      expect(document.cardRows.map((row) => row.label), ['Date', 'From', 'To', 'From balance']);
      expect(document.cardRows[3].value, r'$45.00');
      expect(document.cardRows[0].value, 'Dec 12, 2026, 09:30');
      expect(document.cardRows[1].value, 'fliq account');
      expect(document.cardRows[2].value, 'Tunde Bello · •••• 1234');
      expect(document.shortReference, 'coo_1');
    });

    test('a transfer reads Sent to, is free, and shortens a long reference', () {
      final document = ReceiptDocument.of(ActivityLine.of(_transfer));

      expect(document.headline, 'Sent to Dapper');
      expect(document.headlineBank, isNull);
      expect(document.kindTitle, 'Transfer');
      expect(document.cardRows[1], const ReceiptItem('From', 'fliq account'));
      expect(document.cardRows[2], const ReceiptItem('To', 'Dapper · dapper.fliqaccount.near'));
      expect(document.cardRows[3], const ReceiptItem('Fee', 'Free'));
      expect(document.shortReference, 'tr_01j…y8z9');
    });

    test('money in reads Received from', () {
      final document = ReceiptDocument.of(
        ActivityLine.of(
          ActivityItem(
            id: 'act_in',
            refId: 'tr_2',
            kind: ActivityKind.transferIn,
            status: 'sent',
            at: DateTime(2026, 12, 20),
            partyName: 'Frank',
            usd: '5.00',
          ),
        ),
      );

      expect(document.headline, 'Received from Frank');
      expect(document.cardRows[1].label, 'From');
      expect(document.cardRows[1].value, 'Frank');
      expect(document.cardRows[2], const ReceiptItem('To', 'fliq account'));
    });
  });

  testWidgets('the card is 360 by 640 and shows the five facts, the status and the reference', (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final document = ReceiptDocument.of(ActivityLine.of(_transfer));

    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: ReceiptCard(document: document)),
      ),
    );

    expect(tester.getSize(find.byType(ReceiptCard)), const Size(ReceiptCard.width, ReceiptCard.height));
    expect(find.text('fliq receipt'), findsOneWidget);
    expect(find.text('Sent to Dapper'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text(r'$1,000.00'), findsOneWidget);
    for (final label in ['Amount', 'Date', 'From', 'To', 'Fee', 'Status', 'Reference']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('tr_01j…y8z9'), findsOneWidget);
    expect(find.text('fliq.cash · 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
