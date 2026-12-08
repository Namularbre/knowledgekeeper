import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../data/user.dart';

/// État de la session :
/// - `AsyncLoading` : restauration au démarrage en cours (écran splash) ;
/// - `AsyncData(null)` : personne n'est connecté ;
/// - `AsyncData(user)` : connecté ;
/// - `AsyncError` : impossible de vérifier la session (ex. serveur injoignable au démarrage).
class SessionController extends AsyncNotifier<User?> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  /// Restaure la session enregistrée au démarrage de l'app.
  @override
  Future<User?> build() async {
    final tokens = await _storage.read();
    if (tokens == null) return null;
    if (tokens.isRefreshExpired) {
      await _storage.clear();
      return null;
    }

    try {
      // L'intercepteur rafraîchit l'access token si besoin avant cet appel.
      return await _repository.me();
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _storage.clear();
        return null;
      }
      rethrow;
    }
  }

  /// Connecte l'utilisateur. Lève une [ApiException] en cas d'échec (affichée par l'écran).
  Future<void> login({required String email, required String password}) async {
    final tokens = await _repository.login(email: email, password: password);
    await _storage.save(tokens);
    try {
      final user = await _repository.me();
      state = AsyncData(user);
    } catch (_) {
      await _storage.clear();
      rethrow;
    }
  }

  /// Crée le compte puis connecte directement l'utilisateur.
  Future<void> register({required String email, required String password}) async {
    await _repository.register(email: email, password: password);
    await login(email: email, password: password);
  }

  /// Déconnexion : on vide toujours la session locale, même si l'API ne répond pas.
  Future<void> logout() async {
    final tokens = await _storage.read();
    await _storage.clear();
    state = const AsyncData(null);

    if (tokens != null) {
      // Révocation côté serveur en « best effort » : on n'attend pas et on ignore les erreurs.
      unawaited(_repository.logout(tokens.refreshToken).catchError((_) {}));
    }
  }

  /// Appelé par l'intercepteur quand le refresh token est refusé.
  void onSessionExpired() {
    if (state.value != null) {
      state = const AsyncData(null);
    }
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, User?>(SessionController.new);
