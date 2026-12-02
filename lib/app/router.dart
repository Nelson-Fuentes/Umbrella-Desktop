import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../modules/authentication/application/services/auth_controller.dart';
import '../modules/authentication/application/services/login_controller.dart';
import '../modules/authentication/domain/enums/auth_status.dart';
import '../modules/authentication/infrastructure/views/login_screen.dart';
import '../modules/authentication/infrastructure/views/widgets/user_menu.dart';
import '../modules/workspace/application/services/workspace_controller.dart';
import '../modules/workspace/domain/enums/project_status.dart';
import '../modules/workspace/domain/repositories/project_repository.dart';
import '../modules/workspace/infrastructure/views/home_screen.dart';
import '../modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'splash_screen.dart';

String? authRedirect(AuthStatus status, String path) => switch (status) {
  AuthStatus.unknown => path == '/splash' ? null : '/splash',
  AuthStatus.unauthenticated => path == '/login' ? null : '/login',
  AuthStatus.authenticated =>
    path == '/login' || path == '/splash' ? '/projects' : null,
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

  void showSelectedProject(
    BuildContext context,
    WorkspaceState workspace,
    String id,
  ) {
    if (workspace is WorkspaceData) {
      for (final group in workspace.groups) {
        for (final project in group.projects) {
          if (project.id == id) {
            context.go(
              Uri(
                path: '/projects',
                queryParameters: {'q': project.title},
              ).toString(),
            );
            return;
          }
        }
      }
    }
    context.go('/projects');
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
            redirect: (_, state) async =>
                (await refreshProtectedRoute(state.uri.path)) ?? '/projects',
            pageBuilder: (context, state) {
              final session = auth.session;
              if (session == null) {
                return NoTransitionPage(
                  key: state.pageKey,
                  child: const SizedBox.shrink(),
                );
              }
              final user = session.user;
              final workspace = _WorkspaceScope.of(context);
              return NoTransitionPage(
                key: state.pageKey,
                child: HomeScreen(
                  controller: workspace,
                  onProjects: () => context.go('/projects'),
                  displayName: user.displayName,
                  onProject: (id) =>
                      showSelectedProject(context, workspace.state, id),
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
            path: '/projects',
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
                child: ProjectsWorkspaceScreen(
                  controller: _WorkspaceScope.of(context),
                  currentUserLogin: session.user.login,
                  initialSearch: state.uri.queryParameters['q'] ?? '',
                  onProjects: () => context.go('/projects'),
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
    final initialListingExpired = switch (_controller.state) {
      WorkspaceError(unauthenticated: true) => true,
      _ => false,
    };
    final paginatedListingExpired = ProjectStatus.values.any(
      (group) => _controller.projectListing(group).error?.unauthenticated == true,
    );
    if (initialListingExpired || paginatedListingExpired) {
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
