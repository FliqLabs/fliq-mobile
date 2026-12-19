import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/recovery/domain/entities/passkey.dart';
import 'package:fliq/features/recovery/domain/repositories/recovery_repository.dart';
import 'package:fliq/features/recovery/presentation/cubit/backup_cubit.dart';
import 'package:fliq/features/recovery/presentation/screens/backup_screen.dart';
import 'package:fliq/features/recovery/presentation/screens/passkeys_screen.dart';
import 'package:fliq/features/recovery/presentation/widgets/security_settings.dart';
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
final _second = Passkey(id: 'pk_2', transports: const ['internal'], createdAt: DateTime(2026, 12, 1));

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

  testWidgets('lists each passkey with when it was made and used', (tester) async {
    await show(tester, await loaded(Ok([_first, _second])), PasskeysScreen(now: () => DateTime(2026, 12, 19, 12)));

    expect(find.text('fliq passkey'), findsNWidgets(2));
    expect(find.text('Made 3 Dec 2026 · used 2 days ago'), findsOneWidget);
    expect(find.text('Made 1 Dec 2026'), findsOneWidget);
    expect(find.text('Active'), findsNWidgets(2));
  });

  testWidgets('no passkey says so', (tester) async {
    await show(tester, await loaded(const Ok([])), const PasskeysScreen());

    expect(find.text('No passkey yet. You signed in with email.'), findsOneWidget);
  });

  testWidgets("a failed read says it couldn't load, and pulling down reads again", (tester) async {
    final cubit = await loaded(const Err(OfflineFailure()));
    await show(tester, cubit, const PasskeysScreen());
    expect(find.text("We couldn't load your passkeys. Pull down to try again."), findsOneWidget);

    when(recovery.passkeys).thenAnswer((_) async => Ok([_first]));
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(find.text('fliq passkey'), findsOneWidget);
  });

  testWidgets('Settings shows the passkey count, no backup On or Off, and opens each', (tester) async {
    await show(tester, await loaded(Ok([_first])), ListView(children: const [SecuritySettings()]));

    expect(find.text('1 on this account'), findsOneWidget);
    expect(find.text('On'), findsNothing);
    expect(find.text('Off'), findsNothing);

    await tester.tap(find.text('Account backup'));
    await tester.pumpAndSettle();
    expect(find.text('Your passkey is your backup'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passkeys'));
    await tester.pumpAndSettle();
    expect(find.text('fliq passkey'), findsOneWidget);
  });
}
