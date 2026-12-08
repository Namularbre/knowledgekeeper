import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/application/session_controller.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

Dio _createDio() => Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        responseType: ResponseType.json,
      ),
    );

/// Client HTTP sans authentification : routes publiques (`/version`, login, register, refresh).
final dioProvider = Provider<Dio>((ref) {
  final dio = _createDio();
  ref.onDispose(dio.close);
  return dio;
});

/// Client HTTP authentifié : ajoute le Bearer et gère le refresh automatiquement.
/// À utiliser pour toutes les routes protégées.
final authenticatedDioProvider = Provider<Dio>((ref) {
  final dio = _createDio();
  dio.interceptors.add(
    AuthInterceptor(
      storage: ref.watch(tokenStorageProvider),
      refreshClient: ref.watch(dioProvider),
      // Lu au moment de l'appel (et pas pendant la construction) pour éviter une dépendance circulaire.
      onSessionExpired: () => ref.read(sessionProvider.notifier).onSessionExpired(),
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});
