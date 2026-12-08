import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:knowledge_keeper_client/app.dart';
import 'package:knowledge_keeper_client/core/api/api_exception.dart';
import 'package:knowledge_keeper_client/features/home/data/server_info_repository.dart';

void main() {
  // On remplace l'appel réseau par une valeur fixe pour tester l'écran sans API.
  Future<void> pumpApp(WidgetTester tester, Future<ServerInfo> Function() fetch) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [serverInfoProvider.overrideWith((ref) => fetch())],
        child: const KnowledgeKeeperApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the API version when the server is reachable', (tester) async {
    await pumpApp(tester, () async => const ServerInfo(apiName: 'knowledgeKeeperApi', version: '1.2.3'));

    expect(find.text('Welcome to KnowledgeKeeper'), findsOneWidget);
    expect(find.text('Connected to knowledgeKeeperApi 1.2.3'), findsOneWidget);
  });

  testWidgets('home shows an error and a retry button when the server is down', (tester) async {
    await pumpApp(tester, () async => throw const ApiException(code: 'network_error'));

    expect(find.text('Unable to reach the server. Check your connection.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
