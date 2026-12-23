import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/recovery/domain/entities/passkey.dart';
import 'package:fliq/features/recovery/domain/repositories/recovery_repository.dart';
import 'package:fliq/features/recovery/presentation/cubit/backup_cubit.dart';
import 'package:fliq/features/recovery/presentation/screens/backup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Recovery extends Mock implements RecoveryRepository {}

final _first = Passkey(
  id: 'pk_1',
  transports: const ['internal', 'hybrid'],
  createdAt: DateTime(2026, 12, 3),
  lastUsedAt: DateTime(2026, 12, 17, 12),
);

void main() {
  late _Recovery recovery;

  setUp(() => recovery = _Recovery());

  Future<BackupCubit> loaded(Result<List<Passkey>> passkeys) async {
    when(recovery.passkeys).thenAnswer((_) async => passkeys);
    final cubit = BackupCubit(recovery);
    await cubit.load();
    return cubit;
  }

  Future<void> show(WidgetTester tester, BackupCubit cubit, Widget screen) async {
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('account backup never claims the account is backed up, and says how to check', (tester) async {
    await show(tester, await loaded(Ok([_first])), const BackupScreen());

    expect(find.text('Your passkey is your backup'), findsOneWidget);
    expect(find.textContaining('only if sync is on for your Google account'), findsOneWidget);
    expect(find.text('Open Settings > Google > Password Manager on this phone.'), findsOneWidget);
    expect(find.textContaining('Settings > Passwords & accounts'), findsOneWidget);
    expect(find.text('CHECK IT IS BACKED UP'), findsOneWidget);
    expect(find.text('Your account is backed up'), findsNothing);
    expect(find.byIcon(Icons.verified_user_outlined), findsNothing);
  });

  testWidgets('account backup says what happens if the phone is lost', (tester) async {
    await show(tester, await loaded(const Ok([])), const BackupScreen());

    expect(find.text('IF YOU LOSE THIS PHONE'), findsOneWidget);
    expect(find.textContaining('open fliq and sign in with your passkey'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('not even fliq'), 100);
    expect(find.text('If your passkey was not synced, nobody can reach your balance, not even fliq.'), findsOneWidget);
  });
}
