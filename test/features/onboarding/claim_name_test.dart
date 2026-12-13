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
    'waits while the account is created, then asks for a display name',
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
      const ClaimNameState(text: 'kemi', status: NameStatus.available, claimed: claimed, step: ClaimStep.profile),
    ],
    verify: (_) {
      final keys = verify(() => names.claim(kemi, idempotencyKey: captureAny(named: 'idempotencyKey'))).captured
          .toSet();
      expect(keys, hasLength(1));
    },
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'a name taken in the meantime shows as taken',
    setUp: () =>
        when(() => names.claim(kemi, idempotencyKey: any(named: 'idempotencyKey')))
            .thenAnswer((_) async => const Err(ServerFailure('Taken', status: 409))),
    build: build,
    seed: () => const ClaimNameState(text: 'kemi', status: NameStatus.available),
    act: (cubit) => cubit.claim(),
    expect: () => [
      const ClaimNameState(text: 'kemi', status: NameStatus.available, isWorking: true),
      const ClaimNameState(text: 'kemi', status: NameStatus.taken),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'saves the display name, then finishes',
    setUp: () => when(() => names.saveDisplayName('Kemi Ade')).thenAnswer((_) async => const Ok(named)),
    build: build,
    seed: () => const ClaimNameState(step: ClaimStep.profile, claimed: claimed, displayName: ' Kemi Ade '),
    act: (cubit) => cubit.finish(),
    skip: 1,
    expect: () => [
      const ClaimNameState(step: ClaimStep.profile, claimed: claimed, displayName: ' Kemi Ade ', finished: named),
    ],
  );

  blocTest<ClaimNameCubit, ClaimNameState>(
    'skipping finishes with the claimed account',
    build: build,
    seed: () => const ClaimNameState(step: ClaimStep.profile, claimed: claimed),
    act: (cubit) => cubit.skip(),
    expect: () => [const ClaimNameState(step: ClaimStep.profile, claimed: claimed, finished: claimed)],
    verify: (_) => verifyNever(() => names.saveDisplayName(any())),
  );
}
