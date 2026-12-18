import 'package:go_router/go_router.dart';

import '../screens/pin_auth_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/threat_details_screen.dart';
import 'main_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/auth', builder: (_, __) => const PinAuthScreen()),
    GoRoute(path: '/home', builder: (_, __) => const MainShell()),
    GoRoute(
      path: '/threat/:id',
      builder: (_, state) =>
          ThreatDetailsScreen(threatId: state.pathParameters['id']!),
    ),
  ],
);
