import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/auth/domain/entities/sign_in_link.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/sign_in_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends Mock implements AuthRepository {}

void main() {
  const user = User(id: 'usr_1', fliqName: 'ada.fliqaccount.near');

  group('SignInLink', () {
    test('reads a bare token, a web link and an app link', () {
      expect(SignInLink.tokenIn(' el_abc123 '), 'el_abc123');
      expect(SignInLink.tokenIn('https://fliq.cash/sign-in?token=el_abc123'), 'el_abc123');
      expect(SignInLink.tokenIn('fliq://sign-in?token=el_abc123'), 'el_abc123');
    });

    test('ignores anything else', () {
      expect(SignInLink.tokenIn('hello'), isNull);
      expect(SignInLink.tokenIn('https://fliq.cash/sign-in?token=bad'), isNull);
    });
  });

  group('SignInCubit', () {
    late _Auth auth;

    setUp(() => auth = _Auth());

    blocTest<SignInCubit, SignInState>(
      'moves to the link step once the email is sent',
      setUp: () => when(() => auth.sendLink('ada@example.com')).thenAnswer((_) async => const Ok(null)),
      build: () => SignInCubit(auth),
      act: (cubit) => cubit
        ..emailChanged('ada@example.com')
        ..sendLink(),
      skip: 2,
      expect: () => [const SignInState(step: SignInStep.linkSent, email: 'ada@example.com')],
    );

    blocTest<SignInCubit, SignInState>(
      'does not send an email that cannot be one',
      build: () => SignInCubit(auth),
      act: (cubit) => cubit
        ..emailChanged('ada')
        ..sendLink(),
      expect: () => [const SignInState(email: 'ada')],
      verify: (_) => verifyNever(() => auth.sendLink(any())),
    );

    blocTest<SignInCubit, SignInState>(
      'signs in with a pasted link',
      setUp: () => when(() => auth.verifyLink('el_abc')).thenAnswer((_) async => const Ok(user)),
      build: () => SignInCubit(auth),
      act: (cubit) => cubit.useLink('https://fliq.cash/sign-in?token=el_abc'),
      expect: () => [const SignInState(isBusy: true), const SignInState(user: user)],
    );

    blocTest<SignInCubit, SignInState>(
      'shows why an expired link failed',
      setUp: () =>
          when(() => auth.verifyLink('el_old'))
              .thenAnswer((_) async => const Err(ServerFailure('This link has expired.', status: 401))),
      build: () => SignInCubit(auth),
      act: (cubit) => cubit.useLink('el_old'),
      expect: () => [const SignInState(isBusy: true), const SignInState(error: 'This link has expired.')],
    );
  });
}
