import 'package:flutter_test/flutter_test.dart';

import 'package:knowledge_keeper_client/core/api/json_utils.dart';
import 'package:knowledge_keeper_client/core/storage/token_storage.dart';

void main() {
  group('readList', () {
    // L'API Go renvoie parfois null à la place d'une liste vide.
    test('returns an empty list for null', () {
      expect(readList<int>(null, (json) => json['ID'] as int), isEmpty);
    });

    test('maps PascalCase objects', () {
      final ids = readList<int>([
        {'ID': 1, 'Name': 'A'},
        {'ID': 2, 'Name': 'B'},
      ], (json) => json['ID'] as int);
      expect(ids, [1, 2]);
    });
  });

  test('AuthTokens.fromJson computes expiry dates from durations', () {
    final now = DateTime(2026, 1, 1, 12);
    final tokens = AuthTokens.fromJson({
      'access_token': 'a',
      'refresh_token': 'r',
      'token_type': 'Bearer',
      'expires_in': 900,
      'refresh_expires_in': 604800,
    }, now: now);

    expect(tokens.accessExpiresAt, DateTime(2026, 1, 1, 12, 15));
    expect(tokens.refreshExpiresAt, DateTime(2026, 1, 8, 12));
  });
}
