import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/google/google_account_memory.dart';
import 'package:fliq/core/google/google_sign_in_gateway.dart';
import 'package:fliq/core/passkey/passkey_ceremony.dart';
import 'package:fliq/core/passkey/passkey_memory.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/welcome_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/google/google_fakes.dart';

class _Auth extends Mock implements AuthRepository {}

class _Passkeys extends Mock implements PasskeyCeremony {}

class _Google extends Mock implements GoogleSignInGateway {}

void main() {
  const user = User(id: 'usr_1', fliqName: 'ada.fliq.near');
  const login = PasskeyChallenge(challengeId: 'chl_login', options: {'challenge': 'abc'});
  const register = PasskeyChallenge(challengeId: 'chl_register', options: {'challenge': 'def'});
  const signed = PasskeyResult(credential: {'id': 'cred_old'}, credentialId: 'cred_old');
  const created = PasskeyResult(credential: {'id': 'cred_new'}, credentialId: 'cred_new');

  late _Auth auth;
  late _Passkeys passkeys;
  late _Google google;
  late MemoryPasskeyMemory memory;
  late FakeGoogleAccountKey googleKey;
  late MemoryGoogleAccountMemory googleMemory;

  setUp(() {
    auth = _Auth();
    passkeys = _Passkeys();
    google = _Google();
    when(() => google.isConfigured).thenReturn(true);
    memory = MemoryPasskeyMemory();
    googleKey = FakeGoogleAccountKey();
    googleMemory = MemoryGoogleAccountMemory();
    when(() => auth.passkeyChallenge(PasskeyPurpose.login)).thenAnswer((_) async => const Ok(login));
    when(() => auth.passkeyChallenge(PasskeyPurpose.register)).thenAnswer((_) async => const Ok(register));
    when(() => passkeys.register(register.options)).thenAnswer((_) async => created);
    when(() => auth.finishPasskey(PasskeyPurpose.register, 'chl_register', created.credential))
        .thenAnswer((_) async => const Ok(user));
  });

  WelcomeCubit build() => WelcomeCubit(
    auth: auth,
    passkeys: passkeys,
    memory: memory,
    google: google,
    googleKey: googleKey,
    googleMemory: googleMemory,
  );

  blocTest<WelcomeCubit, WelcomeState>(
    'signs in with a passkey already on the phone and remembers it',
    setUp: () {
      when(() => passkeys.signIn(login.options, allowed: const [])).thenAnswer((_) async => signed);
      when(() => auth.finishPasskey(PasskeyPurpose.login, 'chl_login', signed.credential))
          .thenAnswer((_) async => const Ok(user));
    },
    build: build,
    act: (cubit) => cubit.continueWithPasskey(),
    expect: () => [const WelcomeState(working: SignInMethod.passkey), const WelcomeState(user: user)],
    verify: (_) async {
      expect(await memory.ids(), ['cred_old']);
      verifyNever(() => passkeys.register(any()));
    },
  );

  blocTest<WelcomeCubit, WelcomeState>(
    'creates an account when there is no passkey to sign in with',
    setUp: () => when(() => passkeys.signIn(login.options, allowed: const [])).thenThrow(const PasskeyCancelled()),
    build: build,
    act: (cubit) => cubit.continueWithPasskey(),
    expect: () => [const WelcomeState(working: SignInMethod.passkey), const WelcomeState(user: user)],
    verify: (_) async => expect(await memory.ids(), ['cred_new']),
  );

  blocTest<WelcomeCubit, WelcomeState>(
    'cancelling a known passkey just stops, with no message',
    setUp: () {
      memory = MemoryPasskeyMemory('cred_old');
      when(() => passkeys.signIn(login.options, allowed: ['cred_old'])).thenThrow(const PasskeyCancelled());
    },
    build: build,
    act: (cubit) => cubit.continueWithPasskey(),
    expect: () => [const WelcomeState(working: SignInMethod.passkey), const WelcomeState()],
    verify: (_) => verifyNever(() => passkeys.register(any())),
  );

  blocTest<WelcomeCubit, WelcomeState>(
    'a passkey the server no longer knows is forgotten and a new account is made',
    setUp: () {
      memory = MemoryPasskeyMemory('cred_old');
      when(() => passkeys.signIn(login.options, allowed: ['cred_old'])).thenAnswer((_) async => signed);
      when(() => auth.finishPasskey(PasskeyPurpose.login, 'chl_login', signed.credential))
          .thenAnswer((_) async => const Err(ServerFailure('Unknown passkey', status: 401)));
    },
    build: build,
    act: (cubit) => cubit.continueWithPasskey(),
    expect: () => [const WelcomeState(working: SignInMethod.passkey), const WelcomeState(user: user)],
    verify: (_) async => expect(await memory.ids(), ['cred_new']),
  );

  blocTest<WelcomeCubit, WelcomeState>(
    'says so when fliq cannot be reached',
    setUp: () =>
        when(() => auth.passkeyChallenge(PasskeyPurpose.login)).thenAnswer((_) async => const Err(OfflineFailure())),
    build: build,
    act: (cubit) => cubit.continueWithPasskey(),
    expect: () => [const WelcomeState(working: SignInMethod.passkey), const WelcomeState(message: WelcomeCubit.unreachable)],
  );

  blocTest<WelcomeCubit, WelcomeState>(
    'says so when the phone cannot create a passkey',
    setUp: () {
      when(() => passkeys.signIn(login.options, allowed: const [])).thenThrow(const PasskeyCancelled());
      when(() => passkeys.register(register.options)).thenThrow(const PasskeyFailed('NoCreateOptionException'));
    },
    build: build,
    act: (cubit) => cubit.continueWithPasskey(),
    expect: () => [const WelcomeState(working: SignInMethod.passkey), const WelcomeState(message: WelcomeCubit.couldNotCreate)],
  );

  group('Google', () {
    const working = WelcomeState(working: SignInMethod.google);
    const publicKey = FakeGoogleAccountKey.publicKey;
    Future<String?> idToken() => google.idToken(nonce: FakeGoogleAccountKey.nonce);

    blocTest<WelcomeCubit, WelcomeState>(
      "one tap on a Google account signs in, with the token bound to this phone's key, and remembers it",
      setUp: () {
        when(idToken).thenAnswer((_) async => 'id.token');
        when(() => auth.signInWithGoogle('id.token', publicKey: publicKey)).thenAnswer((_) async => const Ok(user));
      },
      build: build,
      act: (cubit) => cubit.continueWithGoogle(),
      expect: () => [working, const WelcomeState(user: user)],
      verify: (_) async {
        verify(idToken).called(1);
        verify(() => auth.signInWithGoogle('id.token', publicKey: publicKey)).called(1);
        expect(await googleMemory.isGoogle(), isTrue);
      },
    );

    blocTest<WelcomeCubit, WelcomeState>(
      'closing the account picker just stops, with no message',
      setUp: () => when(idToken).thenAnswer((_) async => null),
      build: build,
      act: (cubit) => cubit.continueWithGoogle(),
      expect: () => [working, const WelcomeState()],
      verify: (_) async {
        verifyNever(() => auth.signInWithGoogle(any(), publicKey: any(named: 'publicKey')));
        expect(await googleMemory.isGoogle(), isFalse);
      },
    );

    blocTest<WelcomeCubit, WelcomeState>(
      'a phone that cannot hold the key reads as a Google failure, before Google is asked',
      setUp: () => googleKey = FakeGoogleAccountKey(failure: Exception('no secure storage')),
      build: build,
      act: (cubit) => cubit.continueWithGoogle(),
      expect: () => [working, const WelcomeState(message: WelcomeCubit.couldNotGoogle)],
      verify: (_) => verifyNever(() => google.idToken(nonce: any(named: 'nonce'))),
    );

    blocTest<WelcomeCubit, WelcomeState>(
      'a build without a client id says so instead of crashing',
      setUp: () => when(() => google.isConfigured).thenReturn(false),
      build: build,
      act: (cubit) => cubit.continueWithGoogle(),
      expect: () => [const WelcomeState(message: WelcomeCubit.googleNotSetUp)],
      verify: (_) => verifyNever(() => google.idToken(nonce: any(named: 'nonce'))),
    );

    blocTest<WelcomeCubit, WelcomeState>(
      'says so when Google fails on the phone',
      setUp: () => when(idToken).thenThrow(const GoogleSignInFailed('unknownError')),
      build: build,
      act: (cubit) => cubit.continueWithGoogle(),
      expect: () => [working, const WelcomeState(message: WelcomeCubit.couldNotGoogle)],
    );

    blocTest<WelcomeCubit, WelcomeState>(
      'a server without client ids reads as not set up; a rejected token as a Google failure',
      setUp: () {
        when(idToken).thenAnswer((_) async => 'id.token');
        var calls = 0;
        when(() => auth.signInWithGoogle('id.token', publicKey: publicKey)).thenAnswer(
          (_) async => ++calls == 1
              ? const Err(ServerFailure('Google sign-in is not set up on this server.', status: 503))
              : const Err(ServerFailure('Google sign-in failed.', status: 401)),
        );
      },
      build: build,
      act: (cubit) async {
        await cubit.continueWithGoogle();
        await cubit.continueWithGoogle();
      },
      expect: () => [
        working,
        const WelcomeState(message: WelcomeCubit.googleNotSetUp),
        working,
        const WelcomeState(message: WelcomeCubit.couldNotGoogle),
      ],
    );

    blocTest<WelcomeCubit, WelcomeState>(
      'says so when fliq cannot be reached',
      setUp: () {
        when(idToken).thenAnswer((_) async => 'id.token');
        when(
          () => auth.signInWithGoogle('id.token', publicKey: publicKey),
        ).thenAnswer((_) async => const Err(OfflineFailure()));
      },
      build: build,
      act: (cubit) => cubit.continueWithGoogle(),
      expect: () => [working, const WelcomeState(message: WelcomeCubit.unreachable)],
    );
  });
}
