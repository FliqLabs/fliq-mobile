import 'package:fliq/core/router/app_router.dart';
import 'package:fliq/core/router/routes.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const named = SignedIn(User(id: 'usr_1', fliqName: 'ada.fliq.near'));
  const unnamed = SignedIn(User(id: 'usr_1'));

  test('signed out opens the welcome screen, and email stays reachable', () {
    expect(sessionRedirect(const SignedOut(), Routes.home), Routes.signIn);
    expect(sessionRedirect(const SignedOut(), Routes.signIn), isNull);
    expect(sessionRedirect(const SignedOut(), Routes.email), isNull);
  });

  test('a new account without a name claims one first', () {
    expect(sessionRedirect(unnamed, Routes.signIn), Routes.claimName);
    expect(sessionRedirect(unnamed, Routes.home), Routes.claimName);
    expect(sessionRedirect(unnamed, Routes.claimName), isNull);
  });

  test('an account with a name goes home', () {
    expect(sessionRedirect(named, Routes.signIn), Routes.home);
    expect(sessionRedirect(named, Routes.claimName), Routes.home);
    expect(sessionRedirect(named, Routes.send), isNull);
    expect(sessionRedirect(const SignedIn(null), Routes.loading), Routes.home);
  });
}
