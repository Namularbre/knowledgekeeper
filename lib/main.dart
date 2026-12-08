import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  runApp(
    // ProviderScope : conteneur d'injection de dépendances de Riverpod (équivalent du ServiceCollection en C#).
    // retry désactivé : on préfère afficher l'erreur et laisser l'utilisateur relancer.
    ProviderScope(
      retry: (retryCount, error) => null,
      child: const KnowledgeKeeperApp(),
    ),
  );
}
