/// Chemins des routes, centralisés pour éviter les chaînes en dur.
class AppRoutes {
  const AppRoutes._();

  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const home = '/';
  static const me = '/me';

  /// Routes accessibles sans être connecté.
  static const publicRoutes = {login, register};
}
