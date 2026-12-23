import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/onboarding/domain/entities/fliq_name.dart';
import 'package:fliq/features/onboarding/domain/entities/name_claim.dart';
import 'package:fliq/features/onboarding/domain/repositories/names_repository.dart';
import 'package:fliq/features/onboarding/presentation/cubit/claim_name_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Names extends Mock implements NamesRepository {}

void main() {
  final kemi = FliqName.parse('kemi')!;
  const claimed = User(id: 'usr_1', fliqName: 'kemi.fliq.near');
  const named = User(id: 'usr_1', fliqName: 'kemi.fliq.near', displayName: 'Kemi Ade');

  setUpAll(() => registerFallbackValue(kemi));

  test('fliq names follow the same rules as the iPhone', () {
    expect(FliqName.parse('@Kemi-2')?.value, 'kemi-2');
    expect(FliqName.parse('k'), isNull);
    expect(FliqName.parse('-kemi'), isNull);
    expect(FliqName.parse('ke--mi'), isNull);
    expect(FliqName.parse('kemi ade'), isNull);
    expect(FliqName.parse('a' * 33), isNull);
  });

  late _Names names;

  setUp(() => names = _Names());

  ClaimNameCubit build() => ClaimNameCubit(names, checkDelay: Duration.zero, pendingDelay: Duration.zero);

  blocTest<ClaimNameCubit, ClaimNameState>(
    'a free name can be claimed',
    setUp: () => when(() => names.isAvailable(kemi)).thenAnswer((_) async => const Ok(true)),
    build: build,
    act: (cubit) async {
      cubit.textChanged('Kemi');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    },
    expect: () => [
      const ClaimNameState(text: 'kemi', status: NameStatus.checking),
      const ClaimNameState(text: 'kemi', status: NameStatus.available),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'waits while the account is created, then asks who invited you',
    setUp: () {
      var calls = 0;
      when(() => names.claim(kemi, idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => ++calls == 1 ? const Ok(NameClaimPending()) : const Ok(NameClaimed(claimed)));
    },
    build: build,
    seed: () => const ClaimNameState(text: 'kemi', status: NameStatus.available),
    act: (cubit) => cubit.claim(),
    expect: () => [
      const ClaimNameState(text: 'kemi', status: NameStatus.available, isWorking: true),
      const ClaimNameState(text: 'kemi', status: NameStatus.available, claimed: claimed, step: ClaimStep.invite),
    ],
    verify: (_) {
      final keys = verify(() => names.claim(kemi, idempotencyKey: captureAny(named: 'idempotencyKey'))).captured
          .toSet();
      expect(keys, hasLength(1));
    },
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'a name taken in the meantime shows as taken',
    setUp: () {
      when(() => names.claim(kemi, idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Err(ServerFailure('Taken', status: 409)));
      when(() => names.isAvailable(any())).thenAnswer((_) async => const Ok(false));
    },
    build: build,
    seed: () => const ClaimNameState(text: 'kemi', status: NameStatus.available),
    act: (cubit) => cubit.claim(),
    expect: () => [
      const ClaimNameState(text: 'kemi', status: NameStatus.available, isWorking: true),
      const ClaimNameState(text: 'kemi', status: NameStatus.taken),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'saves the name and what you do, then finishes',
    setUp: () =>
        when(() => names.saveProfile(displayName: 'Kemi Ade', occupation: 'Designer'))
            .thenAnswer((_) async => const Ok(named)),
    build: build,
    seed: () => const ClaimNameState(
      step: ClaimStep.ownAccount,
      claimed: claimed,
      displayName: ' Kemi Ade ',
      occupation: 'Designer',
    ),
    act: (cubit) => cubit.finish(),
    skip: 1,
    expect: () => [
      const ClaimNameState(
        step: ClaimStep.ownAccount,
        claimed: claimed,
        displayName: ' Kemi Ade ',
        occupation: 'Designer',
        finished: named,
      ),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'with nothing to save it finishes with the claimed account',
    build: build,
    seed: () => const ClaimNameState(step: ClaimStep.ownAccount, claimed: claimed),
    act: (cubit) => cubit.finish(),
    expect: () => [const ClaimNameState(step: ClaimStep.ownAccount, claimed: claimed, finished: claimed)],
    verify: (_) => verifyNever(
      () => names.saveProfile(
        displayName: any(named: 'displayName'),
        occupation: any(named: 'occupation'),
      ),
    ),
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'the invite step moves on to the profile',
    build: build,
    seed: () => const ClaimNameState(step: ClaimStep.invite, claimed: claimed),
    act: (cubit) => cubit.toProfile(),
    expect: () => [const ClaimNameState(step: ClaimStep.profile, claimed: claimed)],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'the profile step moves on to your own account',
    build: build,
    seed: () => const ClaimNameState(step: ClaimStep.profile, claimed: claimed),
    act: (cubit) => cubit.toOwnAccount(),
    expect: () => [const ClaimNameState(step: ClaimStep.ownAccount, claimed: claimed)],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'a taken name offers free alternatives, at most three',
    setUp: () {
      when(() => names.isAvailable(any())).thenAnswer((_) async => const Ok(true));
      when(() => names.isAvailable(kemi)).thenAnswer((_) async => const Ok(false));
      when(() => names.isAvailable(FliqName.parse('kemi-pay')!)).thenAnswer((_) async => const Ok(false));
    },
    build: () => ClaimNameCubit(names, checkDelay: Duration.zero, now: () => DateTime(2026, 12, 13)),
    seed: () => const ClaimNameState(displayName: 'Ade Obi'),
    act: (cubit) async {
      cubit.textChanged('kemi');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    },
    expect: () => [
      const ClaimNameState(text: 'kemi', status: NameStatus.checking, displayName: 'Ade Obi'),
      const ClaimNameState(text: 'kemi', status: NameStatus.taken, displayName: 'Ade Obi'),
      const ClaimNameState(
        text: 'kemi',
        status: NameStatus.taken,
        displayName: 'Ade Obi',
        suggestions: ['kemi-a', 'kemi26', 'hey-kemi'],
      ),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'picking a suggestion checks it and clears the list',
    setUp: () => when(() => names.isAvailable(any())).thenAnswer((_) async => const Ok(true)),
    build: build,
    seed: () => const ClaimNameState(text: 'kemi', status: NameStatus.taken, suggestions: ['kemi26']),
    act: (cubit) async {
      cubit.pick('kemi26');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    },
    expect: () => [
      const ClaimNameState(text: 'kemi26', status: NameStatus.checking),
      const ClaimNameState(text: 'kemi26', status: NameStatus.available),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'letters outside the rules read as invalid without a check',
    build: build,
    act: (cubit) => cubit.textChanged('ke mi'),
    expect: () => [const ClaimNameState(text: 'ke mi', status: NameStatus.invalid)],
    verify: (_) => verifyNever(() => names.isAvailable(any())),
  );
}
