import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knowledge_keeper_client/features/auth/application/session_controller.dart';
import 'package:knowledge_keeper_client/features/auth/data/user.dart';

/// Session factice : évite le stockage chiffré et le réseau dans les tests d'écran.
class FakeSessionController extends SessionController {
  FakeSessionController(this._initialUser, {this.loginError});

  final User? _initialUser;

  /// Erreur levée par [login] si renseignée.
  final Object? loginError;

  String? lastLoginEmail;

  @override
  Future<User?> build() async => _initialUser;

  @override
  Future<void> login({required String email, required String password}) async {
    lastLoginEmail = email;
    if (loginError != null) throw loginError!;
    state = AsyncData(User(id: 1, email: email));
  }

  @override
  Future<void> logout() async => state = const AsyncData(null);
}
