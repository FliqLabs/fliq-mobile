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

final _synced = Passkey(
  id: 'pk_1',
  transports: const ['internal', 'hybrid'],
  createdAt: DateTime(2026, 12, 3),
  lastUsedAt: DateTime(2026, 12, 17, 12),
);
final _onPhone = Passkey(id: 'pk_2', transports: const ['internal'], createdAt: DateTime(2026, 12, 1));

void main() {
  late _Recovery recovery;

  setUp(() => recovery = _Recovery());

  Future<BackupCubit> loaded(WidgetTester tester, Result<List<Passkey>> passkeys) async {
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

  testWidgets('a synced passkey reads as backed up, with what to do if the phone is lost', (tester) async {
    await show(tester, await loaded(tester, Ok([_synced])), const BackupScreen());

    expect(find.text('Your account is backed up'), findsOneWidget);
    expect(
      find.text('If you lose this phone, sign in on a new one with the same Google account and your money is there.'),
      findsOneWidget,
    );
    expect(find.text('IF YOU LOSE THIS PHONE'), findsOneWidget);
    expect(find.text('Sign in on your new phone with your passkey. Your balance is there.'), findsOneWidget);
  });

  testWidgets('a passkey only on this phone warns that losing it loses the balance', (tester) async {
    await show(tester, await loaded(tester, Ok([_onPhone])), const BackupScreen());

    expect(find.text('Not backed up yet'), findsOneWidget);
    expect(find.textContaining('nobody can reach your balance, not even fliq'), findsOneWidget);
  });

  testWidgets("a failed read says it couldn't check, and never claims a status", (tester) async {
    await show(tester, await loaded(tester, const Err(OfflineFailure())), const BackupScreen());

    expect(find.text("We couldn't check"), findsOneWidget);
    expect(find.text('Not backed up yet'), findsNothing);
    expect(find.text('Your account is backed up'), findsNothing);
  });

  testWidgets('pulling down reads the passkeys again', (tester) async {
    final cubit = await loaded(tester, const Err(OfflineFailure()));
    await show(tester, cubit, const BackupScreen());
    when(recovery.passkeys).thenAnswer((_) async => Ok([_synced]));

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Your account is backed up'), findsOneWidget);
  });

  testWidgets('lists each passkey, which one syncs, and when it was used', (tester) async {
    await show(
      tester,
      await loaded(tester, Ok([_synced, _onPhone])),
      PasskeysScreen(now: () => DateTime(2026, 12, 19, 12)),
    );

    expect(find.text('Google Password Manager passkey'), findsOneWidget);
    expect(find.text('Passkey on this device'), findsOneWidget);
    expect(find.text('Made 3 Dec 2026 · used 2 days ago'), findsOneWidget);
    expect(find.text('Made 1 Dec 2026'), findsOneWidget);
    expect(find.text('Active'), findsNWidgets(2));
  });

  testWidgets('no passkey says so', (tester) async {
    await show(tester, await loaded(tester, const Ok([])), const PasskeysScreen());

    expect(find.text('No passkey yet. You signed in with email.'), findsOneWidget);
  });

  testWidgets('Settings shows the passkey count and backup, and opens each', (tester) async {
    await show(tester, await loaded(tester, Ok([_synced])), ListView(children: const [SecuritySettings()]));

    expect(find.text('1 on this account'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);

    await tester.tap(find.text('Account backup'));
    await tester.pumpAndSettle();
    expect(find.text('Your account is backed up'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passkeys'));
    await tester.pumpAndSettle();
    expect(find.text('Google Password Manager passkey'), findsOneWidget);
  });

  testWidgets('Settings leaves the backup value empty until it is known', (tester) async {
    await show(
      tester,
      await loaded(tester, const Err(OfflineFailure())),
      ListView(children: const [SecuritySettings()]),
    );

    expect(find.text('On'), findsNothing);
    expect(find.text('Off'), findsNothing);
  });
}
