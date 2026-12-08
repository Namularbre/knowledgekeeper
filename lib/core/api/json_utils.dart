// Aides pour lire le JSON de l'API Go.
//
// Attention : l'API mélange les casses selon le domaine
// (PascalCase pour rôles / classes / matières, snake_case pour auth / documents)
// et peut renvoyer `null` à la place d'une liste vide.

/// Lit une liste d'objets JSON, en traitant `null` comme une liste vide.
List<T> readList<T>(Object? raw, T Function(Map<String, dynamic>) fromJson) {
  if (raw is! List) return <T>[];
  return raw.whereType<Map<String, dynamic>>().map(fromJson).toList();
}

/// Lit une date ISO 8601, null si absente ou invalide.
DateTime? readDate(Object? raw) => raw is String ? DateTime.tryParse(raw) : null;
