import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Ajoute le Bearer à chaque requête et rafraîchit la session quand il le faut.
///
/// C'est un [QueuedInterceptor] : les requêtes passent une par une dans l'intercepteur,
/// donc si plusieurs requêtes reçoivent un 401 en même temps, un seul `/auth/refresh` est fait.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this._storage,
    required this._refreshClient,
    required this._onSessionExpired,
  });

  final TokenStorage _storage;

  /// Client sans cet intercepteur, pour `/auth/refresh` et pour rejouer les requêtes
  /// (sinon on bouclerait sur l'intercepteur).
  final Dio _refreshClient;

  /// Appelé quand la session ne peut plus être prolongée (refresh refusé ou expiré).
  final void Function() _onSessionExpired;

  /// Marge avant expiration : on rafraîchit un peu avant pour éviter un 401 inutile.
  static const _expiryMargin = Duration(seconds: 30);

  /// Clé posée sur une requête déjà rejouée, pour ne jamais rafraîchir deux fois la même.
  static const _retriedKey = 'auth_retried';

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    var tokens = await _storage.read();
    if (tokens == null) {
      return handler.next(options);
    }

    if (tokens.isAccessExpiringWithin(_expiryMargin)) {
      // Si le refresh échoue pour une raison réseau, on garde l'ancien token : la requête échouera d'elle-même.
      tokens = await _refresh(tokens) ?? await _storage.read();
      if (tokens == null) {
        return handler.reject(_sessionExpiredError(options));
      }
    }

    options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    final current = await _storage.read();
    if (current == null) {
      return handler.next(err);
    }

    // Si une autre requête a déjà rafraîchi le token entre-temps, on rejoue directement.
    final sentToken = (options.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');
    final tokens = sentToken == current.accessToken ? await _refresh(current) : current;
    if (tokens == null) {
      return handler.next(err);
    }

    try {
      options.extra[_retriedKey] = true;
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      final response = await _refreshClient.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Échange le refresh token contre une nouvelle paire. Renvoie null si la session est perdue.
  Future<AuthTokens?> _refresh(AuthTokens tokens) async {
    if (tokens.isRefreshExpired) {
      await _expireSession();
      return null;
    }

    try {
      final response = await _refreshClient.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': tokens.refreshToken},
      );
      final refreshed = AuthTokens.fromJson(response.data ?? const {});
      await _storage.save(refreshed);
      return refreshed;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      // 400/401 : refresh token invalide ou révoqué -> déconnexion.
      // Erreur réseau : on garde la session, la requête échouera normalement.
      if (status == 400 || status == 401) {
        await _expireSession();
      }
      return null;
    }
  }

  Future<void> _expireSession() async {
    await _storage.clear();
    _onSessionExpired();
  }

  DioException _sessionExpiredError(RequestOptions options) => DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 401,
          data: const {'error': 'unauthorized'},
        ),
      );
}
