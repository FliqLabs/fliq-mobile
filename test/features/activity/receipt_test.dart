import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/activity/domain/entities/activity_line.dart';
import 'package:fliq/features/activity/domain/entities/receipt_document.dart';
import 'package:fliq/features/activity/presentation/cubit/activity_detail_cubit.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/repositories/cash_out_repository.dart';
import 'package:fliq/features/send/domain/entities/institution.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _CashOuts extends Mock implements CashOutRepository {}

final _payout = ActivityItem(
  id: 'act_coo_1',
  refId: 'coo_1',
  kind: ActivityKind.payout,
  status: 'paid',
  at: DateTime.utc(2026, 12, 12, 9, 30),
  partyName: 'TUNDE BELLO',
  institution: '058',
  last4: '1234',
  usd: '45.00',
  localAmount: '68816.00',
  localCurrency: 'NGN',
  provider: 'paycrest',
);

void main() {
  group('ReceiptDocument', () {
    test('a cash-out reads like a bank proof of payment', () {
      final line = ActivityLine.of(
        _payout,
        institutions: const {'058': Institution(code: '058', name: 'GTBank')},
        bankReference: '000013261219',
      );
      final receipt = ReceiptDocument.of(line);

      expect(receipt.kind, 'CASH OUT');
      expect(receipt.status, 'Completed');
      expect(receipt.tone, ReceiptTone.good);
      expect(receipt.amountLabel, 'They receive');
      expect(receipt.amount, '₦68,816');
      expect(receipt.caption, 'Paid to TUNDE BELLO at GTBank');
      expect(receipt.partyHeading, 'TO');
      expect(receipt.party, const [
        ReceiptItem('Recipient', 'TUNDE BELLO'),
        ReceiptItem('Bank', 'GTBank'),
        ReceiptItem('Account', '•••• 1234', mono: true),
      ]);
      expect(receipt.details.first, const ReceiptItem('Transaction type', 'Cash Out'));
      expect(receipt.details.map((item) => item.label), [
        'Transaction type',
        'They receive',
        'From your balance',
        'Paid out by',
        'fliq reference',
      ]);
      expect(receipt.reference, 'coo_1');
      expect(receipt.proof, const BankProof('000013261219'));
      expect(receipt.fileName, 'fliq-receipt-coo_1');
      expect(ReceiptDocument.day(receipt.date), '12 December 2026');
      expect(ReceiptDocument.clock(receipt.date), '09:30:00 UTC');
    });

    test('a transfer links to its NEAR transaction and drops the sign', () {
      final line = ActivityLine.of(
        ActivityItem(
          id: 'act_t',
          refId: 'tr_1',
          kind: ActivityKind.transferOut,
          status: 'sent',
          at: DateTime.utc(2026, 12, 12),
          partyName: 'Kemi Ade',
          nearAccount: 'kemi.fliqaccount.near',
          usd: '5.00',
          txHash: 'HASH1',
        ),
      );
      final receipt = ReceiptDocument.of(line);

      expect(receipt.kind, 'TRANSFER');
      expect(receipt.amount, '\$5.00');
      expect(receipt.caption, 'Sent to Kemi Ade');
      expect(receipt.party.last, const ReceiptItem('fliq account', '@kemi', mono: true));
      expect(receipt.details.last, const ReceiptItem('Transaction', 'HASH1', mono: true));
      expect(receipt.proof, ExplorerProof(Uri.parse('https://nearblocks.io/txns/HASH1'), network: 'NEAR'));
    });

    test('money in reads FROM, and one still arriving is not completed', () {
      final line = ActivityLine.of(
        ActivityItem(
          id: 'act_d',
          kind: ActivityKind.deposit,
          status: 'pending',
          at: DateTime.utc(2026, 12, 12),
          partyName: 'Received from Solana',
          token: '10 USDC',
          usd: '10.00',
        ),
      );
      final receipt = ReceiptDocument.of(line);

      expect(receipt.partyHeading, 'FROM');
      expect(receipt.status, 'Arriving');
      expect(receipt.tone, ReceiptTone.moving);
      expect(receipt.amountLabel, 'Amount added');
    });

    test('as text, for chats that take no image', () {
      final receipt = ReceiptDocument.of(ActivityLine.of(_payout, bankReference: '000013261219'));
      final text = receipt.asText(issued: DateTime.utc(2026, 12, 19, 8));

      expect(text, startsWith('fliq proof of payment\nCASH OUT · Completed\n\nThey receive: ₦68,816'));
      expect(text, contains('NIP session ID: 000013261219'));
      expect(text, contains('Issued 19 December 2026, 08:00:00 UTC · fliq.cash'));
      expect(text, isNot(contains('\u2014')));
    });
  });

  group('ActivityDetailCubit', () {
    late _CashOuts cashOuts;

    setUp(() => cashOuts = _CashOuts());

    blocTest<ActivityDetailCubit, ActivityDetailState>(
      'reads the bank reference of a paid cash-out',
      setUp: () =>
          when(() => cashOuts.cashOut('coo_1'))
              .thenAnswer((_) async => const Ok(CashOut(id: 'coo_1', stage: CashOutStage.settled, reference: 'NIP1'))),
      build: () => ActivityDetailCubit(cashOuts),
      act: (cubit) => cubit.watch(_payout),
      expect: () => [
        const ActivityDetailState(
          cashOut: CashOut(id: 'coo_1', stage: CashOutStage.settled, reference: 'NIP1'),
        ),
      ],
    );

    blocTest<ActivityDetailCubit, ActivityDetailState>(
      'follows a cash-out on its way until it lands, ahead of the list',
      setUp: () {
        var calls = 0;
        when(() => cashOuts.cashOut('coo_1')).thenAnswer((_) async {
          calls += 1;
          return Ok(CashOut(id: 'coo_1', stage: calls == 1 ? CashOutStage.payingOut : CashOutStage.settled));
        });
      },
      build: () => ActivityDetailCubit(cashOuts, pollEvery: const Duration(milliseconds: 10)),
      act: (cubit) => cubit.watch(_payout.withStatus('pending')),
      wait: const Duration(milliseconds: 60),
      verify: (cubit) {
        verify(() => cashOuts.cashOut('coo_1')).called(2);
        expect(cubit.state.live(_payout.withStatus('pending')).status, 'paid');
      },
    );

    blocTest<ActivityDetailCubit, ActivityDetailState>(
      'leaves every other row alone',
      build: () => ActivityDetailCubit(cashOuts),
      act: (cubit) => cubit.watch(
        ActivityItem(id: 'a', kind: ActivityKind.transferIn, status: 'received', at: DateTime(2026), partyName: 'K'),
      ),
      expect: () => <ActivityDetailState>[],
      verify: (_) => verifyNever(() => cashOuts.cashOut(any())),
    );

    blocTest<ActivityDetailCubit, ActivityDetailState>(
      'keeps the row as listed when the cash-out cannot be read',
      setUp: () => when(() => cashOuts.cashOut('coo_1')).thenAnswer((_) async => const Err(OfflineFailure())),
      build: () => ActivityDetailCubit(cashOuts),
      act: (cubit) => cubit.watch(_payout),
      verify: (cubit) => expect(cubit.state.live(_payout), _payout),
    );
  });
}
