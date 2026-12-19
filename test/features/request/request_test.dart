import 'dart:convert';

import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/core/router/app_router.dart';
import 'package:fliq/core/router/routes.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/request/data/datasources/request_remote_data_source.dart';
import 'package:fliq/features/request/data/repositories/request_repository_impl.dart';
import 'package:fliq/features/request/domain/entities/pay_link.dart';
import 'package:fliq/features/request/domain/entities/payment_request.dart';
import 'package:fliq/features/request/domain/repositories/request_repository.dart';
import 'package:fliq/features/request/presentation/cubit/pay_link_cubit.dart';
import 'package:fliq/features/request/presentation/cubit/request_cubit.dart';
import 'package:fliq/features/request/presentation/cubit/requests_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

import 'request_fixtures.dart';

class _Requests extends Mock implements RequestRepository {}

void main() {
  setUpAll(() => registerFallbackValue(const PayLink(name: 'ada', code: 'ab12')));

  group('reading and writing the API', () {
    final requests = <http.Request>[];
    ApiClient api(Object body, {int status = 200}) => ApiClient(
      http: MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
      }),
      sessions: MemorySessionStore(
        SessionTokens(accessToken: 'a1', refreshToken: 'r1', expiresAt: DateTime.now().add(const Duration(hours: 1))),
      ),
      baseUrl: 'https://api.test',
    );

    setUp(requests.clear);

    test('makes a request in cents, as decimal text, with the Idempotency-Key', () async {
      final remote = RequestRemoteDataSource(api(requestJson(), status: 201));
      final made = await remote.create(cents: 2550, note: 'Dinner', idempotencyKey: 'key-1');

      expect(made, open);
      final sent = requests.single;
      expect(sent.method, 'POST');
      expect(sent.url.path, '/requests');
      expect(sent.headers['Idempotency-Key'], 'key-1');
      expect(jsonDecode(sent.body), {'amount': '25.50', 'note': 'Dinner', 'cash_out_on_arrival': false});
    });

    test('lists, reads and cancels', () async {
      final repository = RequestRepositoryImpl(
        RequestRemoteDataSource(
          api({
            'items': [requestJson()],
          }),
        ),
      );
      final listed = await repository.list();
      expect(listed.fold((_) => null, (items) => items), [open]);
      expect(requests.single.url.path, '/requests');

      final cancelling = RequestRemoteDataSource(api(requestJson(state: 'cancelled')));
      expect((await cancelling.cancel('req_1')).state, RequestState.cancelled);
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.path, '/requests/req_1');
    });

    test('reads how a paid request was paid', () {
      final read = RequestRemoteDataSource.read(
        requestJson(
          state: 'paid',
          paid: {
            'paid_at': '2026-12-19T12:05:00.000Z',
            'payer': 'tunde.fliq.near',
            'token': 'USDC',
            'chain': 'base',
            'amount': '25',
            'fee': '0.10',
            'landed': '24.9',
            'deposit_id': 'dep_1',
          },
        ),
      );
      expect(read, paidRequest());
      expect(read.paid!.landedCents, 2490);
      expect(read.amountCents, 2500);
      expect(read.shortLink, 'fliq.cash/pay/ada/ab12');
    });

    test('reads a public request with no session', () async {
      final remote = RequestRemoteDataSource(
        api({
          'near_account': 'ada.fliq.near',
          'display_name': 'Ada',
          'photo_url': null,
          'amount': '25',
          'note': 'Dinner',
          'state': 'open',
          'sources': <Object>[],
        }),
      );
      final public = await remote.public(const PayLink(name: 'ada', code: 'ab12'));
      expect(public.nearAccount, 'ada.fliq.near');
      expect(requests.single.url.path, '/pay/ada/ab12');
      expect(requests.single.headers['Authorization'], isNull);
    });

    test('a failure comes back as a result, never thrown', () async {
      final repository = RequestRepositoryImpl(
        RequestRemoteDataSource(
          api({
            'error': {'code': 'not_found', 'message': 'No such request.'},
          }, status: 404),
        ),
      );
      final result = await repository.request('req_x');
      expect(result.fold((failure) => failure, (_) => null), isA<ServerFailure>());
    });
  });

  group('pay links', () {
    test('reads every form of a link', () {
      const link = PayLink(name: 'ada', code: 'ab12');
      expect(PayLink.parse(Uri.parse('https://fliq.cash/pay/Ada/ab12')), link);
      expect(PayLink.parse(Uri.parse('https://www.fliq.cash/pay/ada/ab12')), link);
      expect(PayLink.parse(Uri.parse('https://pay.fliq.money/ada/ab12')), link);
      expect(PayLink.parse(Uri.parse('fliq://pay/ada/ab12')), link);
      expect(PayLink.parse(Uri.parse('/pay/ada/ab12')), link);
      expect(link.location, '/pay/ada/ab12');
    });

    test('refuses anything else', () {
      expect(PayLink.parse(Uri.parse('https://evil.example/pay/ada/ab12')), isNull);
      expect(PayLink.parse(Uri.parse('https://fliq.cash/receipt/ada/ab12')), isNull);
      expect(PayLink.parse(Uri.parse('https://fliq.cash/pay/ada')), isNull);
      expect(PayLink.parse(Uri.parse('https://fliq.cash/pay/ada/ab12/more')), isNull);
      expect(PayLink.parse(Uri.parse('/pay')), isNull);
      expect(PayLink.parse(Uri.parse('fliq://send/ada/ab12')), isNull);
    });

    test('says why a request cannot be paid', () {
      const request = PublicRequest(nearAccount: 'ada.fliq.near', amount: '25', note: '', state: 'open');
      expect(request.problem(me: 'tunde.fliq.near'), isNull);
      expect(request.problem(me: 'ada.fliq.near'), contains('your own request'));
      expect(
        const PublicRequest(nearAccount: 'a', amount: '1', note: '', state: 'paid').problem(),
        'This request has already been paid.',
      );
      expect(
        const PublicRequest(nearAccount: 'a', amount: '1', note: '', state: 'cancelled').problem(),
        'This request was cancelled.',
      );
    });

    test('a link opened before sign-in waits, then opens once home', () {
      final pending = PendingLink();
      const named = SignedIn(User(id: 'usr_1', fliqName: 'tunde.fliq.near'));
      final outside = Uri.parse('https://fliq.cash/pay/ada/ab12');

      expect(linkRedirect(const SessionUnknown(), outside, pending), Routes.loading);
      expect(linkRedirect(const SignedOut(), Uri.parse(Routes.signIn), pending), isNull);
      expect(linkRedirect(named, Uri.parse(Routes.loading), pending), '/pay/ada/ab12');
      expect(pending.link, isNull);
      expect(linkRedirect(named, Uri.parse('/pay/ada/ab12'), pending), isNull);
      expect(linkRedirect(named, Uri.parse(Routes.loading), pending), Routes.home);
    });

    test('a link opened while signed in goes straight to Pay', () {
      final pending = PendingLink();
      const named = SignedIn(User(id: 'usr_1', fliqName: 'tunde.fliq.near'));
      expect(linkRedirect(named, Uri.parse('fliq://pay/ada/ab12'), pending), '/pay/ada/ab12');
      expect(linkRedirect(named, Uri.parse(Routes.pay), pending), isNull);
      expect(pending.link, isNull);
    });
  });

  group('RequestCubit', () {
    late _Requests requests;
    late int keys;

    setUp(() {
      requests = _Requests();
      keys = 0;
    });

    RequestCubit cubit({PaymentRequest? opened}) =>
        RequestCubit(requests, opened: opened, pollEvery: const Duration(hours: 1), newKey: () => 'key-${++keys}');

    test('types dollars and cents only, and keeps the note to 120 characters', () async {
      final flow = cubit();
      flow
        ..amountChanged('1')
        ..amountChanged('12')
        ..amountChanged('12.')
        ..amountChanged('12.5')
        ..amountChanged('12.555');
      expect(flow.state.amount, '12.5');
      expect(flow.state.cents, 1250);
      flow.noteChanged('x' * 200);
      expect(flow.state.note.length, 120);
      expect(flow.state.canCreate, isTrue);
      flow.amountChanged('');
      expect(flow.state.canCreate, isFalse);
      await flow.close();
    });

    test('makes the link and shows it', () async {
      when(
        () => requests.create(
          cents: any(named: 'cents'),
          note: any(named: 'note'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => Ok(open));
      final flow = cubit()
        ..amountChanged('25')
        ..noteChanged('  Dinner ');
      await flow.create();

      expect(flow.state.stage, RequestStage.link);
      expect(flow.state.request, open);
      verify(
        () => requests.create(
          cents: 2500,
          note: 'Dinner',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      await flow.close();
    });

    test('a retry sends the same key; a changed amount gets a new one', () async {
      final sent = <String>[];
      var answers = [
        const Err<PaymentRequest>(OfflineFailure()),
        const Err<PaymentRequest>(ServerFailure('boom', status: 500)),
        Ok(open),
      ];
      when(
        () => requests.create(
          cents: any(named: 'cents'),
          note: any(named: 'note'),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((call) async {
        sent.add(call.namedArguments[#idempotencyKey] as String);
        final answer = answers.first;
        answers = answers.sublist(1);
        return answer;
      });
      final flow = cubit()..amountChanged('25');
      await flow.create();
      expect(flow.state.stage, RequestStage.asking);
      expect(flow.state.error, const OfflineFailure().message);
      await flow.create();
      expect(flow.state.error, "The link didn't get made. Try again in a moment.");
      expect(sent[0], sent[1]);

      flow.amountChanged('250');
      await flow.create();
      expect(sent[2], isNot(sent[1]));
      expect(flow.state.stage, RequestStage.link);
      await flow.close();
    });

    test('watches until paid, then stops asking', () async {
      var reads = 0;
      when(() => requests.request('req_1')).thenAnswer((_) async {
        reads++;
        return reads == 1 ? Ok(open) : Ok(paidRequest());
      });
      final flow = cubit(opened: open);
      await flow.refresh();
      expect(flow.state.request!.state, RequestState.open);
      await flow.refresh();
      expect(flow.state.request!.state, RequestState.paid);
      await flow.refresh();
      expect(reads, 2);
      await flow.close();
    });

    test('cancels an open request', () async {
      when(() => requests.cancel('req_1')).thenAnswer((_) async => Ok(cancelledRequest()));
      final flow = cubit(opened: open);
      await flow.cancel();
      expect(flow.state.request!.state, RequestState.cancelled);
      expect(flow.state.isCancelling, isFalse);
      await flow.close();
    });

    test('a request paid just before cancelling shows as paid', () async {
      when(() => requests.cancel('req_1'))
          .thenAnswer((_) async => const Err(ServerFailure('This request is already paid.', status: 409)));
      when(() => requests.request('req_1')).thenAnswer((_) async => Ok(paidRequest()));
      final flow = cubit(opened: open);
      await flow.cancel();
      expect(flow.state.request!.state, RequestState.paid);
      expect(flow.state.error, isNull);
      await flow.close();
    });

    test('a failed cancel says so and keeps the link open', () async {
      when(() => requests.cancel('req_1')).thenAnswer((_) async => const Err(OfflineFailure()));
      final flow = cubit(opened: open);
      await flow.cancel();
      expect(flow.state.request!.isOpen, isTrue);
      expect(flow.state.error, "The request didn't cancel. Try again in a moment.");
      await flow.close();
    });
  });

  group('RequestsCubit', () {
    test('splits open requests from finished ones', () async {
      final requests = _Requests();
      when(requests.list).thenAnswer((_) async => Ok([open, paidRequest(), cancelledRequest()]));
      final list = RequestsCubit(requests);
      await list.load();
      expect(list.state.load, RequestsLoad.ready);
      expect(list.state.open, [open]);
      expect(list.state.finished.length, 2);
      await list.close();
    });

    test('a failed reload keeps what is on screen', () async {
      final requests = _Requests();
      when(requests.list).thenAnswer((_) async => Ok([open]));
      final list = RequestsCubit(requests);
      await list.load();
      when(requests.list).thenAnswer((_) async => const Err(OfflineFailure()));
      await list.load();
      expect(list.state.load, RequestsLoad.ready);
      expect(list.state.items, [open]);

      final empty = RequestsCubit(requests);
      await empty.load();
      expect(empty.state.load, RequestsLoad.failed);
      await list.close();
      await empty.close();
    });
  });

  group('PayLinkCubit', () {
    const link = PayLink(name: 'ada', code: 'ab12');
    const public = PublicRequest(nearAccount: 'ada.fliq.near', amount: '25', note: 'Dinner', state: 'open');

    Future<PayLinkState> opened(Result<PublicRequest> answer, {String? me}) async {
      final requests = _Requests();
      when(() => requests.public(any())).thenAnswer((_) async => answer);
      final cubit = PayLinkCubit(requests);
      await cubit.open(link, me: me);
      final state = cubit.state;
      await cubit.close();
      return state;
    }

    test('an open request is ready to pay', () async {
      expect(await opened(const Ok(public)), const PayLinkReady(public));
    });

    test('your own request is refused', () async {
      expect(await opened(const Ok(public), me: 'ada.fliq.near'), isA<PayLinkProblem>());
    });

    test('a missing request is refused; offline leaves Pay to the user', () async {
      expect(
        await opened(const Err(ServerFailure('No such request.', status: 404))),
        const PayLinkProblem(PayLinkCubit.missing),
      );
      expect(await opened(const Err(OfflineFailure())), const PayLinkUnchecked());
    });
  });
}
