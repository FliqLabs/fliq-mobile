import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/receive/presentation/screens/fliq_name_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/inter_font.dart';

class _Auth extends Mock implements AuthRepository {}

void main() {
  setUpAll(loadInter);

  testWidgets('shows the handle to share, never the account under it', (tester) async {
    tester.view.physicalSize = const Size(393, 852) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final auth = _Auth();
    when(() => auth.signedOut).thenAnswer((_) => const Stream.empty());
    final session = SessionCubit(auth)..signedIn(const User(id: 'usr_1', fliqName: 'ada.fliqaccount.near'));
    addTearDown(session.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: session,
        child: MaterialApp(theme: AppTheme.dark, home: const FliqNameScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Your fliq name'), findsOneWidget);
    expect(find.text('Anyone on fliq pays you instantly, with no fee.'), findsOneWidget);
    expect(find.text('@ada'), findsOneWidget);
    expect(find.textContaining('fliqaccount'), findsNothing);
    expect(find.text('Copy fliq name'), findsOneWidget);
    expect(find.text('Request an amount'), findsOneWidget);

    await tester.tap(find.text('Copy fliq name'));
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);
  });
}
