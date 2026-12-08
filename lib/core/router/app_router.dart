import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/application/session_controller.dart';
import '../../features/auth/data/user.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/me_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/errors/presentation/not_found_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import 'app_routes.dart';

export 'app_routes.dart';

/// Garde d'authentification : décide où envoyer l'utilisateur selon l'état de la session.
/// Renvoie null pour laisser la navigation se faire.
String? authRedirect(AsyncValue<User?> session, String location) {
  // Restauration en cours, ou session impossible à vérifier : on reste sur le splash.
  if (!session.hasValue || session.hasError) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final loggedIn = session.value != null;
  final onPublicRoute = AppRoutes.publicRoutes.contains(location);

  if (!loggedIn) {
    return onPublicRoute ? null : AppRoutes.login;
  }
  if (onPublicRoute || location == AppRoutes.splash) {
    return AppRoutes.home;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  // go_router réévalue `redirect` à chaque notification de ce listenable.
  final sessionChanges = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: sessionChanges,
    redirect: (context, state) => authRedirect(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (context, state) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (context, state) => const RegisterScreen()),
      GoRoute(path: AppRoutes.home, builder: (context, state) => const HomeScreen()),
      GoRoute(path: AppRoutes.me, builder: (context, state) => const MeScreen()),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );

  ref.onDispose(() {
    sessionChanges.dispose();
    router.dispose();
  });
  return router;
});
