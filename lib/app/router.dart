import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'splash_screen.dart';

GoRouter createRouter() => GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      redirect: (_, _) => '/login',
      builder: (_, _) => const SplashScreen(),
    ),
    GoRoute(path: '/login', builder: (_, _) => const Scaffold()),
  ],
);
