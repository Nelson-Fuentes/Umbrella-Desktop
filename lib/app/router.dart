import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../modules/agent_chat/infrastructure/core_chat_gateway.dart';
import '../modules/agent_chat/application/chat_views.dart';
import '../modules/agent_chat/infrastructure/views/chat_screen.dart';
import '../modules/authentication/application/services/auth_controller.dart';
import '../modules/authentication/application/services/login_controller.dart';
import '../modules/authentication/domain/enums/auth_status.dart';
import '../modules/authentication/infrastructure/views/login_screen.dart';
import '../modules/authentication/infrastructure/views/widgets/user_menu.dart';
import '../modules/project_config/application/services/project_config_controller.dart';
import '../modules/project_config/domain/repositories/project_config_repository.dart';
import '../modules/project_config/infrastructure/repositories/core_project_config_repository.dart';
import '../modules/project_config/infrastructure/views/project_config_screen.dart';
import '../modules/project_config/infrastructure/views/project_overview_screen.dart';
import '../modules/project_config/infrastructure/views/widgets/active_project_sidebar_card.dart';
import '../modules/project_config/infrastructure/views/widgets/known_projects_section.dart';
import '../modules/terminal/infrastructure/views/terminal_panel.dart';
import '../modules/workspace/application/services/workspace_controller.dart';
import '../modules/workspace/domain/enums/project_status.dart';
import '../modules/workspace/domain/repositories/project_repository.dart';
import '../modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import '../modules/workspace/infrastructure/views/widgets/sidebar.dart';
import '../modules/workspace/infrastructure/views/widgets/workspace_shell.dart';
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
  ProjectRepository projects, {
  ProjectConfigRepository projectConfig = const CoreProjectConfigRepository(),
}) {
  Future<String?> refreshProtectedRoute(String path) async {
    await auth.refresh();
    return authRedirect(auth.status, path);
  }

  Future<void> selectProject(
    BuildContext context,
    ProjectConfigController config,
    String id,
    {bool configure = false}
  ) async {
    await config.switchProject(id);
    if (context.mounted && config.activeProjectId == id) {
      if (configure) {
        _openConfiguration(context);
      } else {
        context.go('/projects/overview');
      }
    }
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
        builder: (context, state, child) {
          final session = auth.session;
          if (session == null) return const SizedBox.shrink();
          return _WorkspaceSession(
            key: ValueKey(session.id),
            repository: projects,
            projectConfig: projectConfig,
            selectProject: selectProject,
            configSelected: state.uri.path == '/projects/config',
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
              final workspace = _WorkspaceScope.of(context);
              return NoTransitionPage(
                key: state.pageKey,
                child: ProjectsWorkspaceScreen(
                  controller: workspace.controller,
                  currentUserLogin: session.user.login,
                  addedProjectsBuilder: (search, {required compact}) =>
                      KnownProjectsSection(
                        controller: workspace.projectConfig,
                        search: search,
                        compact: compact,
                        onRemoved: compact
                            ? null
                            : (_) => workspace.controller.refreshProjects(),
                        onSelect: (id) =>
                            selectProject(context, workspace.projectConfig, id),
                        onConfigure: (id) =>
                            selectProject(context, workspace.projectConfig, id, configure: true),
                      ),
                  initialSearch: state.uri.queryParameters['q'] ?? '',
                  onProjects: () => context.go('/projects'),
                  onConfigureProject: (project) => context.push(Uri(
                    path: '/projects/config',
                    queryParameters: {
                      'add': '1',
                      'project': project.nodeId,
                      'q': workspace.controller.projectSearchTerm,
                    },
                  ).toString()),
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
          GoRoute(
            path: '/projects/overview',
            redirect: (_, state) => refreshProtectedRoute(state.uri.path),
            pageBuilder: (context, state) {
              final workspace = _WorkspaceScope.of(context);
              return NoTransitionPage(
                key: state.pageKey,
                child: ProjectOverviewScreen(
                  controller: workspace.projectConfig,
                  data: _overviewData(context),
                  onProjects: () => context.go('/projects'),
                  onConfigure: () => _openConfiguration(context),
                  onChat: () => context.push('/projects/chat'),
                  onNewSession: () => context.push('/projects/chat?new=1'),
                ),
              );
            },
          ),
          GoRoute(
            path: '/projects/chat',
            redirect: (_, state) => refreshProtectedRoute(state.uri.path),
            pageBuilder: (context, state) {
              final config = _WorkspaceScope.of(context).projectConfig;
              return NoTransitionPage(
                key: state.pageKey,
                child: ListenableBuilder(
                  listenable: config,
                  builder: (context, _) => ChatScreen(
                    key: ValueKey((config.activeProjectId, state.uri.query)),
                    gateway: const CoreChatGateway(),
                    displayName: auth.session?.user.displayName,
                    onConfiguration: () => _openConfiguration(context),
                    onOverview: () => context.go('/projects/overview'),
                    onProjects: () => context.go('/projects'),
                    onBack: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/projects/overview');
                      }
                    },
                    initialSession: state.uri.queryParameters['session'],
                    startNewSession: state.uri.queryParameters['new'] == '1',
                    buildTerminal: (commands, onAttach) => TerminalPanel(commands: commands, onAttachOutput: onAttach),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: '/projects/config',
            redirect: (_, state) => refreshProtectedRoute(state.uri.path),
            pageBuilder: (context, state) {
              final session = auth.session;
              if (session == null) {
                return NoTransitionPage(
                  key: state.pageKey,
                  child: const SizedBox.shrink(),
                );
              }
              final workspace = _WorkspaceScope.of(context);
              final controller = workspace.controller;
              final githubProject = state.uri.queryParameters['project'];
              void closeSetup() {
                if (githubProject == null) {
                  context.go('/projects/config');
                  return;
                }
                controller.refreshProjects();
                context.go(Uri(
                  path: '/projects',
                  queryParameters: {'q': state.uri.queryParameters['q'] ?? ''},
                ).toString());
              }
              return NoTransitionPage(
                key: state.pageKey,
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, child) {
                    final workspaceState = controller.state;
                    return WorkspaceShell(
                      sidebar: Sidebar(
                        groups: workspaceState is WorkspaceData
                            ? workspaceState.groups
                            : const [],
                        loading: workspaceState is WorkspaceLoading,
                        footer: UserMenu(
                          displayName: session.user.displayName,
                          avatarUrl: session.user.avatarUrl,
                          providerName: auth.providerName,
                          onLogout: auth.logout,
                        ),
                        onProjects: () => context.go('/projects'),
                        addedProjects: KnownProjectsSection(
                          controller: workspace.projectConfig,
                          compact: true,
                          onRemoved: (wasActive) {
                            controller.refreshProjects();
                            if (wasActive) {
                              context.go(Uri(
                                path: '/projects',
                                queryParameters: {
                                  'q': controller.projectSearchTerm,
                                },
                              ).toString());
                            }
                          },
                          onSelect: (id) =>
                              selectProject(context, workspace.projectConfig, id),
                          onConfigure: (id) =>
                              selectProject(context, workspace.projectConfig, id, configure: true),
                        ),
                      ),
                      child: child!,
                    );
                  },
                  child: ProjectConfigScreen(
                    controller: workspace.projectConfig,
                    owner: session.user.login,
                    addingProject: state.uri.queryParameters['add'] == '1',
                    githubProjectNodeId: githubProject,
                    onProjectAdded: closeSetup,
                    onCancelSetup: closeSetup,
                    onBack: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/projects/overview');
                      }
                    },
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

void _openConfiguration(BuildContext context) {
  if (GoRouterState.of(context).uri.path != '/projects/config') {
    context.push('/projects/config');
  }
}

Future<OverviewData> _overviewData(BuildContext context) async {
  const gateway = CoreChatGateway();
  Future<List<T>> available<T>(Future<List<T>> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return [];
    }
  }
  final agents = available(gateway.listAgents);
  final usage = available(gateway.usage);
  final sessions = available(() => gateway.sessions(''));
  return (
    agents: [
      for (final agent in await agents)
        (title: agent.name, detail: switch (agent.status) {
          'available' => agent.enabled ? 'Disponible' : 'Desactivado',
          'not_installed' => 'No instalado',
          _ => 'No disponible',
        }, open: null),
    ],
    usage: [
      for (final limit in await usage)
        (
          agent: agentName(limit.agent),
          group: limit.model ??
              (limit.label == agentName(limit.agent) ? '' : limit.label),
          label: switch (limit.window) {
            'hours' => '5 horas',
            'weekly' => 'Semanal',
            _ => limit.label,
          },
          percent: limit.percent,
          resetAt: limit.resetAt,
        ),
    ],
    sessions: [
      for (final session in (await sessions).take(3))
        (title: session.title,
          detail: '${agentName(session.choice.agent)}${session.running ? ' · respondiendo' : ''}',
          open: () {
            if (context.mounted) {
              context.push(Uri(
                path: '/projects/chat', queryParameters: {'session': session.id},
              ).toString());
            }
          }),
    ],
  );
}

class _WorkspaceSession extends StatefulWidget {
  const _WorkspaceSession({
    super.key,
    required this.repository,
    required this.projectConfig,
    required this.configSelected,
    required this.selectProject,
    required this.onUnauthenticated,
    required this.child,
  });

  final ProjectRepository repository;
  final ProjectConfigRepository projectConfig;
  final bool configSelected;
  final Future<void> Function(BuildContext, ProjectConfigController, String)
      selectProject;
  final VoidCallback onUnauthenticated;
  final Widget child;

  @override
  State<_WorkspaceSession> createState() => _WorkspaceSessionState();
}

class _WorkspaceSessionState extends State<_WorkspaceSession> {
  late final _controller = WorkspaceController(widget.repository);
  late final _projectConfig = ProjectConfigController(widget.projectConfig);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_workspaceChanged);
    _projectConfig.addListener(_activeProjectChanged);
    unawaited(_controller.load());
    unawaited(_projectConfig.load());
  }

  void _activeProjectChanged() {
    unawaited(
      _controller.setActiveUmbrellaProject(_projectConfig.activeProjectId),
    );
  }

  void _workspaceChanged() {
    final initialListingExpired = switch (_controller.state) {
      WorkspaceError(unauthenticated: true) => true,
      _ => false,
    };
    final paginatedListingExpired = _controller
        .projectListing(ProjectStatus.pendienteDeAgregar)
        .error?.unauthenticated == true;
    if (initialListingExpired || paginatedListingExpired) {
      widget.onUnauthenticated();
    }
  }

  @override
  Widget build(BuildContext context) => _WorkspaceScope(
    controller: _controller,
    projectConfig: _projectConfig,
    child: SidebarProjectNavigation(
      onHome: () => context.go('/'),
      activeProject: ActiveProjectSidebarCard(
        controller: _projectConfig,
        configSelected: widget.configSelected,
        onSelect: (id) => widget.selectProject(context, _projectConfig, id),
        onConfig: () => _openConfiguration(context),
        onChat: () => context.push('/projects/chat'),
        onOverview: () => context.go('/projects/overview'),
        onAdd: () => context.push('/projects/config?add=1'),
      ),
      child: widget.child,
    ),
  );

  @override
  void dispose() {
    _projectConfig.removeListener(_activeProjectChanged);
    _controller.dispose();
    _projectConfig.dispose();
    super.dispose();
  }
}

class _WorkspaceScope extends InheritedWidget {
  const _WorkspaceScope({
    required this.controller,
    required this.projectConfig,
    required super.child,
  });

  final WorkspaceController controller;
  final ProjectConfigController projectConfig;

  static _WorkspaceScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WorkspaceScope>()!;

  @override
  bool updateShouldNotify(_WorkspaceScope oldWidget) =>
      controller != oldWidget.controller ||
      projectConfig != oldWidget.projectConfig;
}
