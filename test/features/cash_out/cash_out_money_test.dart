import 'dart:convert';

import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/features/cash_out/data/datasources/cash_out_remote_data_source.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_quote.dart';
import 'package:fliq/features/cash_out/domain/entities/cash_out_rate.dart';
import 'package:fliq/features/cash_out/domain/entities/local_money.dart';
import 'package:fliq/features/cash_out/domain/entities/payout_country.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('LocalMoney', () {
    test('reads decimals and rates as integers', () {
      expect(LocalMoney.hundredths('29954.3'), 2995430);
      expect(LocalMoney.hundredths('20'), 2000);
      expect(LocalMoney.hundredths('x'), 0);
      expect(LocalMoney.rateE4(1497.716), 14977160);
      expect(LocalMoney.rateE4('128.80355'), 1288035);
    });

    test('shows whole units, rates and fees', () {
      expect(LocalMoney.whole('₦', 2995432), '₦29,954');
      expect(LocalMoney.whole('₦', 2995450), '₦29,955');
      expect(LocalMoney.rate('₦', 14977160), '₦1,497.71');
      expect(LocalMoney.fee('KSh', 1288), 'KSh12.88');
    });

    test('a quote shows its rate after fees and its fee in the local currency', () {
      const quote = CashOutQuote(
        sendId: 's',
        cashOutId: 'c',
        toName: 'T',
        usdCents: 2000,
        feeCents: 10,
        receiveHundredths: 2995432,
        currency: 'NGN',
        approval: Approval(body: '{}', rpId: 'fliq.cash', credentialIds: []),
      );
      expect(quote.totalCents, 2010);
      expect(quote.rateE4, 14977160);
      expect(quote.feeHundredths, 14977);
    });

    test('the rate estimates both ways without doubles', () {
      const rate = CashOutRate(currency: 'NGN', perDollarE4: 14977160);
      expect(rate.localFor(100), 1497);
      expect(rate.centsFor(1497), 100);
      expect(rate.centsFor(1498), 101);
    });

    test('every payout country takes its own number lengths', () {
      expect(PayoutCountry.ng.takes('0123456789'), isTrue);
      expect(PayoutCountry.ng.takes('012345678'), isFalse);
      expect(PayoutCountry.ke.takes('0712345678'), isTrue);
      expect(PayoutCountry.of('ke'), PayoutCountry.ke);
      expect(PayoutCountry.of(null), PayoutCountry.ng);
    });
  });

  group('CashOutRemoteDataSource', () {
    final requests = <http.Request>[];

    CashOutRemoteDataSource source(Map<String, Object?> Function(http.Request) answer) {
      requests.clear();
      return CashOutRemoteDataSource(
        ApiClient(
          http: MockClient((request) async {
            requests.add(request);
            return http.Response(jsonEncode(answer(request)), 200);
          }),
          sessions: MemorySessionStore(
            SessionTokens(accessToken: 'a', refreshToken: 'r', expiresAt: DateTime.now().add(const Duration(hours: 1))),
          ),
          baseUrl: 'https://api.test',
        ),
      );
    }

    test('drafts to the saved account with the idempotency key and reads the quote', () async {
      final remote = source(
        (_) => {
          'send_id': 'sos_1',
          'to_name': 'TUNDE BELLO',
          'usd': '20.00',
          'fee_usd': '0.10',
          'receive': {'amount': '29954.32', 'currency': 'NGN'},
          'cash_out_id': 'coo_1',
          'crossing_id': null,
          'approval': {
            'body': '{}',
            'rp_id': 'fliq.cash',
            'credential_ids': ['cred'],
          },
        },
      );
      final quote = await remote.draft(recipientId: 'rcp_1', usd: '20.00', key: 'k1');

      expect(requests.single.url.path, '/sends/dollars');
      expect(requests.single.headers['Idempotency-Key'], 'k1');
      expect(jsonDecode(requests.single.body), {
        'to': {'recipient_id': 'rcp_1'},
        'usd': '20.00',
      });
      expect(quote.cashOutId, 'coo_1');
      expect(quote.usdCents, 2000);
      expect(quote.feeCents, 10);
      expect(quote.receiveHundredths, 2995432);
    });

    test('approves with the stamp and the key', () async {
      final remote = source((_) => {'send_id': 'sos_1', 'state': 'sending'});
      await remote.approve('sos_1', const PasskeyProof('stamp'), key: 'k2');

      expect(requests.single.url.path, '/sends/sos_1/approve');
      expect(requests.single.headers['Idempotency-Key'], 'k2');
      expect(jsonDecode(requests.single.body), {'stamp': 'stamp'});
    });

    test('reads where a cash-out is, with the bank reference', () async {
      final remote = source(
        (_) => {
          'cash_out_id': 'coo_1',
          'state': 'with_provider',
          'fiat_reference': null,
          'amount': '20.00',
          'total': '20.10',
          'currency': 'NGN',
          'amount_out_minor': '2995432',
          'rate': '1497.716',
          'valid_until': '2026-12-19T10:30:00Z',
          'created_at': '2026-12-19T10:00:00Z',
        },
      );
      final cashOut = await remote.cashOut('coo_1');

      expect(requests.single.url.path, '/money/cash-outs/coo_1');
      expect(cashOut.stage, CashOutStage.withProvider);
      expect(cashOut.phase, CashOutPhase.moving);
    });

    test('asks a Kenyan bank in its own country', () async {
      final remote = source(
        (_) => {'bank': '68', 'number': '0123456789012', 'account_name': 'WANJIRU K', 'institution': 'Equity Bank'},
      );
      await remote.verify(PayoutCountry.ke, '68', '0123456789012');

      expect(jsonDecode(requests.single.body), {'bank': '68', 'number': '0123456789012', 'country': 'ke'});
    });

    test('reads the rate for the account currency', () async {
      final remote = source((_) => {'rate': 128.8035, 'currency': 'kes'});
      final rate = await remote.rate(PayoutCountry.ke);

      expect(requests.single.url.path, '/rates/usdc/kes');
      expect(rate.perDollarE4, 1288035);
    });
  });
}
