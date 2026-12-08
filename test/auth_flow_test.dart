import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:knowledge_keeper_client/app.dart';
import 'package:knowledge_keeper_client/core/api/api_exception.dart';
import 'package:knowledge_keeper_client/features/auth/application/session_controller.dart';
import 'package:knowledge_keeper_client/features/auth/data/user.dart';
import 'package:knowledge_keeper_client/features/home/data/server_info_repository.dart';

import 'helpers.dart';

void main() {
  Future<FakeSessionController> pumpApp(
    WidgetTester tester, {
    User? user,
    Object? loginError,
  }) async {
    final session = FakeSessionController(user, loginError: loginError);
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          sessionProvider.overrideWith(() => session),
          serverInfoProvider.overrideWith(
            (ref) async => const ServerInfo(apiName: 'api', version: '1'),
          ),
        ],
        child: const KnowledgeKeeperApp(),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  testWidgets('a signed-out user lands on the login screen', (tester) async {
    await pumpApp(tester);

    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('No account yet? Create one'), findsOneWidget);
  });

  testWidgets('login validates the form before calling the API', (tester) async {
    final session = await pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
    expect(session.lastLoginEmail, isNull);
  });

  testWidgets('a successful login redirects to home', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'bob@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Signed in as bob@example.com'), findsOneWidget);
  });

  testWidgets('a login error from the API is displayed', (tester) async {
    await pumpApp(
      tester,
      loginError: const ApiException(code: 'invalid_credentials', statusCode: 401),
    );

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'bob@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
  });

  testWidgets('the register link opens the register screen', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();

    expect(find.text('Create an account'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Confirm password'), findsOneWidget);
  });

  testWidgets('signing out from the account screen goes back to login', (tester) async {
    await pumpApp(tester, user: const User(id: 7, email: 'carol@example.com'));

    await tester.tap(find.byTooltip('My account'));
    await tester.pumpAndSettle();
    expect(find.text('carol@example.com'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('No account yet? Create one'), findsOneWidget);
  });
}
