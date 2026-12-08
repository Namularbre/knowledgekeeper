import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:knowledge_keeper_client/core/router/app_router.dart';
import 'package:knowledge_keeper_client/features/auth/data/user.dart';

void main() {
  const user = User(id: 1, email: 'a@b.c');

  test('stays on splash while the session is being restored', () {
    expect(authRedirect(const AsyncLoading(), AppRoutes.home), AppRoutes.splash);
    expect(authRedirect(const AsyncLoading(), AppRoutes.splash), isNull);
  });

  test('stays on splash when the session could not be checked', () {
    expect(authRedirect(AsyncError(Exception(), StackTrace.empty), AppRoutes.home), AppRoutes.splash);
  });

  test('sends signed-out users to login, except on public routes', () {
    expect(authRedirect(const AsyncData(null), AppRoutes.home), AppRoutes.login);
    expect(authRedirect(const AsyncData(null), AppRoutes.splash), AppRoutes.login);
    expect(authRedirect(const AsyncData(null), AppRoutes.login), isNull);
    expect(authRedirect(const AsyncData(null), AppRoutes.register), isNull);
  });

  test('sends signed-in users away from login, register and splash', () {
    expect(authRedirect(const AsyncData(user), AppRoutes.login), AppRoutes.home);
    expect(authRedirect(const AsyncData(user), AppRoutes.register), AppRoutes.home);
    expect(authRedirect(const AsyncData(user), AppRoutes.splash), AppRoutes.home);
    expect(authRedirect(const AsyncData(user), AppRoutes.me), isNull);
  });
}
