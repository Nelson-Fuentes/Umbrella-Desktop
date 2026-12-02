import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../modules/authentication/application/services/auth_controller.dart';
import '../modules/authentication/application/services/login_controller.dart';
import '../modules/authentication/domain/enums/auth_status.dart';
import '../modules/authentication/infrastructure/views/login_screen.dart';
import '../modules/authentication/infrastructure/views/widgets/user_menu.dart';
import '../modules/workspace/application/services/workspace_controller.dart';
import '../modules/workspace/domain/repositories/project_repository.dart';
import '../modules/workspace/infrastructure/views/home_screen.dart';
import '../modules/workspace/infrastructure/views/project_screen.dart';
import 'splash_screen.dart';

String? authRedirect(AuthStatus status, String path) => switch (status) {
  AuthStatus.unknown => path == '/splash' ? null : '/splash',
  AuthStatus.unauthenticated => path == '/login' ? null : '/login',
  AuthStatus.authenticated =>
    path == '/login' || path == '/splash' ? '/' : null,
};

GoRouter createRouter(
  AuthController auth,
  LoginController login,
  ProjectRepository projects,
) {
  Future<String?> refreshProtectedRoute(String path) async {
    await auth.refresh();
    return authRedirect(auth.status, path);
  }

  void openProject(BuildContext context, String id) {
    context.goNamed('project', pathParameters: {'id': id});
  }

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (_, state) => authRedirect(auth.status, state.uri.path),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => SplashScreen(onRestore: auth.restore),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) =>
            LoginScreen(controller: login, sessionExpired: auth.expired),
      ),
      ShellRoute(
        builder: (_, _, child) {
          final session = auth.session;
          if (session == null) return const SizedBox.shrink();
          return _WorkspaceSession(
            key: ValueKey(session.id),
            repository: projects,
            onUnauthenticated: () => auth.sessionUnavailable(session.id),
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/',
            // Also check this route when the global guard redirects here from splash.
            redirect: (_, state) => refreshProtectedRoute(state.uri.path),
            pageBuilder: (context, state) {
              final session = auth.session;
              if (session == null) {
                return NoTransitionPage(
                  key: state.pageKey,
                  child: const SizedBox.shrink(),
                );
              }
              final user = session.user;
              return NoTransitionPage(
                key: state.pageKey,
                child: HomeScreen(
                  controller: _WorkspaceScope.of(context),
                  onProjects: () => context.go('/'),
                  displayName: user.displayName,
                  onProject: (id) => openProject(context, id),
                  autofocusSearch: state.uri.queryParameters['search'] == '1',
                  footer: UserMenu(
                    displayName: user.displayName,
                    avatarUrl: user.avatarUrl,
                    providerName: auth.providerName,
                    onLogout: auth.logout,
                  ),
                ),
              );
            },
          ),
          GoRoute(
            name: 'project',
            path: '/projects/:id',
            redirect: (_, state) => refreshProtectedRoute(state.uri.path),
            pageBuilder: (context, state) {
              final session = auth.session;
              if (session == null) {
                return NoTransitionPage(
                  key: state.pageKey,
                  child: const SizedBox.shrink(),
                );
              }
              return NoTransitionPage(
                key: state.pageKey,
                child: ProjectScreen(
                  projectId: state.pathParameters['id']!,
                  repository: projects,
                  workspace: _WorkspaceScope.of(context),
                  onUnauthenticated: () => auth.sessionUnavailable(session.id),
                  onHome: () => context.go('/'),
                  onSearch: () => context.go('/?search=1'),
                  onProject: (id) => openProject(context, id),
                  footer: UserMenu(
                    displayName: session.user.displayName,
                    avatarUrl: session.user.avatarUrl,
                    providerName: auth.providerName,
                    onLogout: auth.logout,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ],
  );
}

class _WorkspaceSession extends StatefulWidget {
  const _WorkspaceSession({
    super.key,
    required this.repository,
    required this.onUnauthenticated,
    required this.child,
  });

  final ProjectRepository repository;
  final VoidCallback onUnauthenticated;
  final Widget child;

  @override
  State<_WorkspaceSession> createState() => _WorkspaceSessionState();
}

class _WorkspaceSessionState extends State<_WorkspaceSession> {
  late final _controller = WorkspaceController(widget.repository);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_workspaceChanged);
    unawaited(_controller.load());
  }

  void _workspaceChanged() {
    if (_controller.state case WorkspaceError(unauthenticated: true)) {
      widget.onUnauthenticated();
    }
  }

  @override
  Widget build(BuildContext context) =>
      _WorkspaceScope(controller: _controller, child: widget.child);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _WorkspaceScope extends InheritedWidget {
  const _WorkspaceScope({required this.controller, required super.child});

  final WorkspaceController controller;

  static WorkspaceController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WorkspaceScope>()!.controller;

  @override
  bool updateShouldNotify(_WorkspaceScope oldWidget) =>
      controller != oldWidget.controller;
}
