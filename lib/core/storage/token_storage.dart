import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Paire de tokens renvoyée par `/auth/login` et `/auth/refresh`.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime refreshExpiresAt;

  /// Construit les tokens à partir de la réponse de l'API (snake_case, durées en secondes).
  factory AuthTokens.fromJson(Map<String, dynamic> json, {DateTime? now}) {
    final issuedAt = now ?? DateTime.now();
    return AuthTokens(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      accessExpiresAt: issuedAt.add(Duration(seconds: (json['expires_in'] as num).toInt())),
      refreshExpiresAt: issuedAt.add(Duration(seconds: (json['refresh_expires_in'] as num).toInt())),
    );
  }

  bool get isRefreshExpired => DateTime.now().isAfter(refreshExpiresAt);

  /// Vrai si l'access token expire dans moins de [margin] : on le rafraîchit avant d'appeler l'API.
  bool isAccessExpiringWithin(Duration margin) =>
      DateTime.now().add(margin).isAfter(accessExpiresAt);
}

/// Stockage chiffré des tokens (Keystore sur Android, Credential Manager sur Windows).
///
/// Garde aussi une copie en mémoire pour ne pas relire le stockage chiffré à chaque requête.
class TokenStorage {
  TokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  AuthTokens? _cache;
  bool _loaded = false;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _accessExpiresAtKey = 'access_expires_at';
  static const _refreshExpiresAtKey = 'refresh_expires_at';

  Future<void> save(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    await _storage.write(key: _accessTokenKey, value: tokens.accessToken);
    await _storage.write(key: _refreshTokenKey, value: tokens.refreshToken);
    await _storage.write(key: _accessExpiresAtKey, value: tokens.accessExpiresAt.toIso8601String());
    await _storage.write(key: _refreshExpiresAtKey, value: tokens.refreshExpiresAt.toIso8601String());
  }

  /// Renvoie null si aucune session complète n'est enregistrée.
  Future<AuthTokens?> read() async {
    if (_loaded) return _cache;

    final values = await _storage.readAll();
    final access = values[_accessTokenKey];
    final refresh = values[_refreshTokenKey];
    final accessExpiresAt = DateTime.tryParse(values[_accessExpiresAtKey] ?? '');
    final refreshExpiresAt = DateTime.tryParse(values[_refreshExpiresAtKey] ?? '');

    _loaded = true;
    if (access == null || refresh == null || accessExpiresAt == null || refreshExpiresAt == null) {
      _cache = null;
    } else {
      _cache = AuthTokens(
        accessToken: access,
        refreshToken: refresh,
        accessExpiresAt: accessExpiresAt,
        refreshExpiresAt: refreshExpiresAt,
      );
    }
    return _cache;
  }

  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _accessExpiresAtKey);
    await _storage.delete(key: _refreshExpiresAtKey);
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => TokenStorage(const FlutterSecureStorage()),
);
