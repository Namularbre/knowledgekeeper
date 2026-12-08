import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import 'user.dart';

/// Appels HTTP du domaine auth. Ne gère pas l'état : voir SessionController.
class AuthRepository {
  AuthRepository({required Dio publicClient, required Dio authenticatedClient})
      : _public = publicClient,
        _authenticated = authenticatedClient;

  final Dio _public;
  final Dio _authenticated;

  Future<AuthTokens> login({required String email, required String password}) => _guard(() async {
        final response = await _public.post<Map<String, dynamic>>(
          '/auth/login',
          data: {'email': email, 'password': password},
        );
        return AuthTokens.fromJson(response.data ?? const {});
      });

  Future<User> register({required String email, required String password}) => _guard(() async {
        final response = await _public.post<Map<String, dynamic>>(
          '/auth/register',
          data: {'email': email, 'password': password},
        );
        return User.fromJson(response.data ?? const {});
      });

  Future<User> me() => _guard(() async {
        final response = await _authenticated.get<Map<String, dynamic>>('/auth/me');
        return User.fromJson(response.data ?? const {});
      });

  /// Révoque le refresh token côté serveur.
  /// Note : la route n'existe pas encore sur toutes les versions de l'API, l'appelant ignore l'échec.
  Future<void> logout(String refreshToken) => _guard(() async {
        await _public.post<void>('/auth/logout', data: {'refresh_token': refreshToken});
      });

  /// Convertit les erreurs dio en ApiException, pour que l'UI n'ait qu'un seul type d'erreur à gérer.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    publicClient: ref.watch(dioProvider),
    authenticatedClient: ref.watch(authenticatedDioProvider),
  ),
);
