import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:knowledge_keeper_client/app.dart';
import 'package:knowledge_keeper_client/core/api/api_exception.dart';
import 'package:knowledge_keeper_client/features/auth/application/session_controller.dart';
import 'package:knowledge_keeper_client/features/auth/data/user.dart';
import 'package:knowledge_keeper_client/features/home/data/server_info_repository.dart';

import 'helpers.dart';

void main() {
  const user = User(id: 42, email: 'alice@example.com');

  // On remplace la session et l'appel réseau par des valeurs fixes pour tester l'écran sans API.
  Future<void> pumpHome(WidgetTester tester, Future<ServerInfo> Function() fetch) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          sessionProvider.overrideWith(() => FakeSessionController(user)),
          serverInfoProvider.overrideWith((ref) => fetch()),
        ],
        child: const KnowledgeKeeperApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the user and the API version when the server is reachable', (tester) async {
    await pumpHome(tester, () async => const ServerInfo(apiName: 'knowledgeKeeperApi', version: '1.2.3'));

    expect(find.text('Welcome to KnowledgeKeeper'), findsOneWidget);
    expect(find.text('Signed in as alice@example.com'), findsOneWidget);
    expect(find.text('Connected to knowledgeKeeperApi 1.2.3'), findsOneWidget);
  });

  testWidgets('home shows an error and a retry button when the server is down', (tester) async {
    await pumpHome(tester, () async => throw const ApiException(code: 'network_error'));

    expect(find.text('Unable to reach the server. Check your connection.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
