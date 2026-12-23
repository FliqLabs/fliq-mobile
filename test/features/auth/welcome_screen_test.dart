import 'package:fliq/core/google/google_account_memory.dart';
import 'package:fliq/core/google/google_sign_in_gateway.dart';
import 'package:fliq/core/passkey/passkey_ceremony.dart';
import 'package:fliq/core/passkey/passkey_memory.dart';
import 'package:fliq/core/widgets/google_mark.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/welcome_cubit.dart';
import 'package:fliq/features/auth/presentation/screens/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/google/google_fakes.dart';

class _Auth extends Mock implements AuthRepository {}

class _Passkeys extends Mock implements PasskeyCeremony {}

class _Google extends Mock implements GoogleSignInGateway {}

void main() {
  late _Google google;

  setUp(() {
    google = _Google();
    when(() => google.isConfigured).thenReturn(false);
  });

  Widget app() => BlocProvider(
    create: (_) => WelcomeCubit(
      auth: _Auth(),
      passkeys: _Passkeys(),
      memory: MemoryPasskeyMemory(),
      google: google,
      googleKey: FakeGoogleAccountKey(),
      googleMemory: MemoryGoogleAccountMemory(),
    ),
    child: const MaterialApp(home: WelcomeScreen(playsVideo: false)),
  );

  testWidgets('offers a passkey first, then Google, then email', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();

    final passkey = tester.getCenter(find.text('Continue with passkey'));
    final googleButton = tester.getCenter(find.text('Continue with Google'));
    final email = tester.getCenter(find.text('Use email instead'));
    expect(find.byType(GoogleMark), findsOneWidget);
    expect(passkey.dy, lessThan(googleButton.dy));
    expect(googleButton.dy, lessThan(email.dy));
  });

  testWidgets('a build without a Google client id says so when the button is tapped', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();

    await tester.tap(find.text('Continue with Google'));
    await tester.pump();

    expect(find.text(WelcomeCubit.googleNotSetUp), findsOneWidget);
    verifyNever(() => google.idToken(nonce: any(named: 'nonce')));
  });
}
