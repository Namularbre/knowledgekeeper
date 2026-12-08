import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/errors/presentation/not_found_screen.dart';
import '../../features/home/presentation/home_screen.dart';

/// Chemins des routes, centralisés pour éviter les chaînes en dur.
class AppRoutes {
  const AppRoutes._();

  static const home = '/';
}

/// Router de l'app. La redirection vers /login (garde d'auth) arrive en phase 1.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
  ref.onDispose(router.dispose);
  return router;
});
