import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../modules/agent_chat/infrastructure/core_chat_gateway.dart';
import '../modules/agent_chat/application/chat_views.dart';
import '../modules/agent_chat/application/chat_controller.dart';
import '../modules/agent_chat/infrastructure/views/widgets/chat_search_dialog.dart';
import '../modules/agent_chat/infrastructure/views/chat_screen.dart';
import '../modules/authentication/application/services/auth_controller.dart';
import '../modules/authentication/application/services/login_controller.dart';
import '../modules/authentication/domain/enums/auth_status.dart';
import '../modules/authentication/infrastructure/views/login_screen.dart';
import '../modules/authentication/infrastructure/views/widgets/user_menu.dart';
import '../modules/knowledge_vault/application/vault_controller.dart';
import '../modules/knowledge_vault/application/vault_feed_gateway.dart';
import '../modules/knowledge_vault/application/vault_removal_gateway.dart';
import '../modules/knowledge_vault/infrastructure/core_vault_gateway.dart';
import '../modules/knowledge_vault/infrastructure/views/remove_vault_dialog.dart';
import '../modules/knowledge_vault/infrastructure/views/rules_editor.dart';
import '../modules/knowledge_vault/infrastructure/views/vault_location_page.dart';
import '../modules/knowledge_vault/infrastructure/views/vault_settings_page.dart';
import '../modules/project_config/application/services/project_config_controller.dart';
import '../modules/project_config/domain/entities/project_configuration.dart';
import '../modules/project_config/domain/repositories/project_config_repository.dart';
import '../modules/project_config/infrastructure/views/dialogs/publish_local_repo_dialog.dart';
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
import '../shared/errors/user_message.dart';
import '../shared/system_notifier.dart';
import '../shared/widgets/error_message.dart';
import '../shared/widgets/notice.dart';
import '../shared/widgets/sidebar_navigation.dart';
import '../shared/widgets/state_card.dart';
import '../shared/widgets/workspace_shell.dart';
import 'splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';

String? authRedirect(AuthStatus status, String path) => switch (status) {
  AuthStatus.unknown => path == '/splash' ? null : '/splash',
  AuthStatus.unauthenticated => path == '/login' ? null : '/login',
  AuthStatus.authenticated =>
    path == '/login' || path == '/splash' ? '/projects' : null,
};

final _validQueryIdPattern = RegExp(r'^[A-Za-z0-9._:=-]+$');

String? _validatedQueryId(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return _validQueryIdPattern.hasMatch(trimmed) ? trimmed : null;
}

void _back(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

Future<void> _selectProject(
  BuildContext context,
  ProjectConfigController config,
  String id, {
  bool configure = false,
}) async {
  final delegate = GoRouter.of(context).routerDelegate;
  final page = delegate.currentConfiguration.lastOrNull?.pageKey;
  await config.switchProject(id);
  if (context.mounted &&
      page != null &&
      delegate.currentConfiguration.lastOrNull?.pageKey == page &&
      config.activeProjectId == id) {
    if (configure) {
      _openConfiguration(context);
    } else {
      context.go('/projects/overview');
    }
  }
}

GoRouter createRouter(
  AuthController auth,
  LoginController login,
  ProjectRepository projects, {
  ProjectConfigRepository projectConfig = const CoreProjectConfigRepository(),
  CoreChatGateway chatGateway = const CoreChatGateway(),
  CoreVaultGateway vaultGateway = const CoreVaultGateway(),
  SystemNotifier? notifier,
}) {
  Future<String?> refreshProtectedRoute(String path) async {
    await auth.refresh();
    return authRedirect(auth.status, path);
  }

  Future<String?> refreshVaultRoute(
    BuildContext context,
    GoRouterState state,
  ) async {
    final target = await refreshProtectedRoute(state.uri.path);
    if (target != null) return target;
    if (context.mounted &&
        _WorkspaceScope.maybeOf(context)?.projectConfig.activeProjectId ==
            null) {
      return '/projects';
    }
    return null;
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
            chatGateway: chatGateway,
            vaultGateway: vaultGateway,
            path: state.uri.path,
            activePage:
                GoRouter.of(
                  context,
                ).routerDelegate.currentConfiguration.lastOrNull?.pageKey ??
                state.pageKey,
            footer: UserMenu(
              displayName: session.user.displayName,
              avatarUrl: session.user.avatarUrl,
              providerName: auth.providerName,
              onLogout: auth.logout,
            ),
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
                  addedProjectsBuilder: (search) => KnownProjectsSection(
                    controller: workspace.projectConfig,
                    search: search,
                    onRemoved: (_) => workspace.controller.refreshProjects(),
                    onSelect: (id) =>
                        _selectProject(context, workspace.projectConfig, id),
                    onConfigure: (id) => _selectProject(
                      context,
                      workspace.projectConfig,
                      id,
                      configure: true,
                    ),
                  ),
                  initialSearch: state.uri.queryParameters['q'] ?? '',
                  onConfigureProject: (project) => context.push(
                    Uri(
                      path: '/projects/config',
                      queryParameters: {
                        'add': '1',
                        'project': project.nodeId,
                        'q': workspace.controller.projectSearchTerm,
                      },
                    ).toString(),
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
                  data: workspace.overviewData(state.pageKey),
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
              final workspace = _WorkspaceScope.of(context);
              final config = workspace.projectConfig;
              final sessionParam = _validatedQueryId(
                state.uri.queryParameters['session'],
              );
              final initialDraft = switch (state.extra) {
                _FeedNavigation(:final prompt) => prompt,
                final String draft => draft,
                _ => null,
              };
              final sendInitialDraft =
                  initialDraft != null &&
                  initialDraft.trim().isNotEmpty &&
                  state.uri.queryParameters['send'] == '1';
              return NoTransitionPage(
                key: state.pageKey,
                child: ListenableBuilder(
                  listenable: config,
                  builder: (context, _) => ChatScreen(
                    key: ValueKey((config.activeProjectId, state.uri.query)),
                    gateway: chatGateway,
                    noteApproval: vaultGateway,
                    notifier: notifier,
                    onSidebarConnection: (chat, connected) =>
                        workspace.connectChat(state.pageKey, chat, connected),
                    sidebarVisible:
                        MediaQuery.sizeOf(context).width >=
                        _chatSidebarMinWidth,
                    onToggleTheme: workspace.onToggleTheme,
                    onConfiguration: () => _openConfiguration(context),
                    onOverview: () => context.go('/projects/overview'),
                    onProjects: () => context.go('/projects'),
                    onBack: () => _back(context, '/projects/overview'),
                    initialSession: sessionParam,
                    initialDraft: initialDraft,
                    sendInitialDraft: sendInitialDraft,
                    buildSessionActions:
                        state.uri.queryParameters['feed'] == '1'
                        ? (sessionId, running) {
                            final projectId = config.activeProjectId;
                            if (projectId == null ||
                                sessionId != sessionParam) {
                              return const SizedBox.shrink();
                            }
                            return VaultFeedChatActions(
                              projectId: projectId,
                              gateway: vaultGateway,
                              running: running,
                              loadAgents: () => _vaultFeedAgents(chatGateway),
                              loadSessions: () =>
                                  _vaultFeedSessions(chatGateway),
                              onRules: () =>
                                  context.push('/projects/vault/rules'),
                              onOpenChat: (session, prompt, baseline) =>
                                  _openVaultFeedChat(
                                    context,
                                    session,
                                    prompt,
                                    baseline,
                                  ),
                              baseline: state.extra is _FeedNavigation
                                  ? (state.extra as _FeedNavigation).baseline
                                  : null,
                            );
                          }
                        : null,
                    startNewSession: state.uri.queryParameters['new'] == '1',
                    buildTerminal: (commands, onAttach) => TerminalPanel(
                      commands: commands,
                      onAttachOutput: onAttach,
                    ),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: '/projects/vault/rules',
            redirect: refreshVaultRoute,
            pageBuilder: (context, state) {
              final config = _WorkspaceScope.of(context).projectConfig;
              return NoTransitionPage(
                key: state.pageKey,
                child: ListenableBuilder(
                  listenable: config,
                  builder: (context, _) {
                    final projectId = config.activeProjectId;
                    if (projectId == null) {
                      return const Center(
                        child: StateCard.empty(
                          title: 'Selecciona un proyecto.',
                        ),
                      );
                    }
                    return RulesEditor(
                      key: ValueKey(projectId),
                      projectId: projectId,
                      gateway: vaultGateway,
                      agentRulesGateway: vaultGateway,
                      loadAgents: () async => [
                        for (final agent in await _availableAgents(chatGateway))
                          (
                            id: agent.id,
                            name: agent.name,
                            models: agent.models,
                            freeModelEntry: agent.freeModelEntry,
                          ),
                      ],
                      onOpenChat: (chat) => context.push(
                        Uri(
                          path: '/projects/chat',
                          queryParameters: {
                            'session': chat.sessionId,
                            'send': '1',
                          },
                        ).toString(),
                        extra: chat.prompt,
                      ),
                      onClose: () => _back(context, '/projects/config'),
                    );
                  },
                ),
              );
            },
          ),
          GoRoute(
            path: '/projects/vault',
            redirect: refreshVaultRoute,
            pageBuilder: (context, state) {
              final config = _WorkspaceScope.of(context).projectConfig;
              return NoTransitionPage(
                key: state.pageKey,
                child: ListenableBuilder(
                  listenable: config,
                  builder: (context, _) {
                    final projectId = config.activeProjectId;
                    if (projectId == null) {
                      return const Center(
                        child: StateCard.empty(
                          title:
                              'Selecciona un proyecto para configurar el Vault.',
                        ),
                      );
                    }
                    return _ProjectVaultRoute(
                      key: ValueKey(projectId),
                      projectId: projectId,
                      vaultGateway: vaultGateway,
                      chatGateway: chatGateway,
                      repositoryPath: config.activeProject?.localPath,
                      submodules: config.configuration?.submodules ?? const [],
                      onCreateRepository: () =>
                          _createVaultRepository(context, config),
                      loadRepositories: () async => [
                        for (final entry in await config.adminRepositories())
                          (
                            name: entry.repository.fullName,
                            path: entry.repository.name,
                            url:
                                'https://github.com/${entry.repository.fullName}.git',
                          ),
                      ],
                      onClose: () => _back(context, '/projects/config'),
                    );
                  },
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
              final githubProject = _validatedQueryId(
                state.uri.queryParameters['project'],
              );
              void closeSetup() {
                if (githubProject == null) {
                  context.go('/projects/config');
                  return;
                }
                controller.refreshProjects();
                context.go(
                  Uri(
                    path: '/projects',
                    queryParameters: {
                      'q': state.uri.queryParameters['q'] ?? '',
                    },
                  ).toString(),
                );
              }

              return NoTransitionPage(
                key: state.pageKey,
                child: ProjectConfigScreen(
                  controller: workspace.projectConfig,
                  owner: session.user.login,
                  addingProject: state.uri.queryParameters['add'] == '1',
                  githubProjectNodeId: githubProject,
                  onProjectAdded: closeSetup,
                  onCancelSetup: closeSetup,
                  onConfigureVault: () async {
                    final id = workspace.projectConfig.activeProjectId;
                    await context.push('/projects/vault');
                    if (context.mounted &&
                        workspace.projectConfig.activeProjectId == id) {
                      await workspace.projectConfig.load();
                    }
                  },
                  onLinkVaultFolder: (path) async {
                    final config = workspace.projectConfig;
                    final id = config.activeProjectId;
                    if (id == null) return;
                    try {
                      await vaultGateway.linkSameRepository(id, path);
                      if (context.mounted && config.activeProjectId == id) {
                        await config.load();
                      }
                    } catch (error) {
                      if (!context.mounted) return;
                      Notice.show(context, title: userMessage(error));
                    }
                  },
                  onRemoveVault: () async {
                    final config = workspace.projectConfig;
                    final id = config.activeProjectId;
                    if (id == null) return;
                    try {
                      final vault = await vaultGateway.removalPreview(id);
                      if (!context.mounted || config.activeProjectId != id) {
                        return;
                      }
                      if (vault == null ||
                          await _confirmVaultRemoval(
                            context,
                            vaultGateway,
                            id,
                            vault,
                          )) {
                        if (context.mounted && config.activeProjectId == id) {
                          await config.load();
                        }
                      }
                    } catch (error) {
                      if (!context.mounted) return;
                      Notice.show(context, title: userMessage(error));
                    }
                  },
                  onProjectAddedForVault: () {
                    controller.refreshProjects();
                    context.go('/projects/vault');
                  },
                  onBack: () => _back(context, '/projects/overview'),
                ),
              );
            },
          ),
        ],
      ),
    ],
  );
}

Future<VaultSubmodule?> _createVaultRepository(
  BuildContext context,
  ProjectConfigController config,
) async {
  RepositoryRef? created;
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => RepositoryDraftDialog(
      title: 'Crear repositorio en GitHub',
      confirmLabel: 'Crear repositorio',
      loadOwners: config.destinationOwners,
      suggestedName: 'Umbrella-Vault',
      description:
          'Se crea en GitHub y se agrega como submódulo del repositorio de '
          'especificaciones.',
      submit: (dialogContext, draft) async {
        created = await config.createForSetup(RepositoryRole.vault, draft);
        return created != null ? '' : config.error;
      },
    ),
  );
  final repository = created;
  if (saved != true || repository == null) return null;
  return (
    name: repository.name,
    path: repository.name,
    url: 'https://github.com/${repository.fullName}.git',
  );
}

class _ProjectVaultRoute extends StatefulWidget {
  const _ProjectVaultRoute({
    super.key,
    required this.projectId,
    required this.vaultGateway,
    required this.chatGateway,
    required this.onClose,
    this.repositoryPath,
    this.submodules = const [],
    this.onCreateRepository,
    this.loadRepositories,
  });

  final Future<List<VaultSubmodule>> Function()? loadRepositories;
  final Future<VaultSubmodule?> Function()? onCreateRepository;
  final String projectId;
  final CoreVaultGateway vaultGateway;
  final CoreChatGateway chatGateway;
  final VoidCallback onClose;
  final String? repositoryPath;
  final List<VaultSubmodule> submodules;

  @override
  State<_ProjectVaultRoute> createState() => _ProjectVaultRouteState();
}

class _FeedNavigation {
  const _FeedNavigation(this.prompt, this.baseline);

  final String? prompt;
  final Map<String, String>? baseline;
}

Future<List<ChatAgent>> _availableAgents(CoreChatGateway chatGateway) async => [
  for (final agent in await chatGateway.listAgents())
    if (agent.available) agent,
];

Future<List<FeedAgent>> _vaultFeedAgents(CoreChatGateway chatGateway) async => [
  for (final agent in await _availableAgents(chatGateway))
    (
      id: agent.id,
      name: agent.name,
      models: agent.models,
      freeModelEntry: agent.freeModelEntry,
      efforts: (model) => {
        for (final effort in agent.efforts(model)) effort: effortName(effort),
      },
    ),
];

Future<List<FeedSession>> _vaultFeedSessions(
  CoreChatGateway chatGateway,
) async => [
  for (final session in await chatGateway.sessions('Alimentación del Vault'))
    (id: session.id, title: session.title),
];

void _openVaultFeedChat(
  BuildContext context,
  String session,
  String? prompt,
  Map<String, String>? baseline,
) => context.push(
  Uri(
    path: '/projects/chat',
    queryParameters: {
      'session': session,
      'feed': '1',
      if (prompt != null) 'send': '1',
    },
  ).toString(),
  extra: _FeedNavigation(prompt, baseline),
);

Future<bool> _confirmVaultRemoval(
  BuildContext context,
  VaultRemovalGateway gateway,
  String projectId,
  VaultRemoval vault, {
  bool replace = false,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RemoveVaultDialog(
        vault: vault,
        replace: replace,
        unlink: () => gateway.unlink(projectId, vault),
      ),
    ) ??
    false;

class _ProjectVaultRouteState extends State<_ProjectVaultRoute> {
  late final _controller = VaultController(
    widget.vaultGateway,
    widget.projectId,
  );
  late Future<VaultRemoval?> _linked = _loadVault();

  Future<VaultRemoval?> _loadVault() =>
      widget.vaultGateway.removalPreview(widget.projectId);

  Future<void> _remove(VaultRemoval vault, bool replace) async {
    final removed = await _confirmVaultRemoval(
      context,
      widget.vaultGateway,
      widget.projectId,
      vault,
      replace: replace,
    );
    if (!mounted || !removed) return;
    if (replace) {
      setState(() => _linked = _loadVault());
    } else {
      widget.onClose();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _linked,
    builder: (context, linked) {
      if (linked.connectionState != ConnectionState.done) {
        return const Center(
          child: StateCard.loading(title: 'Cargando configuración del Vault…'),
        );
      }
      if (linked.hasError) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: WorkspaceLayout.maxWidth,
            ),
            child: Padding(
              padding: WorkspaceLayout.pagePadding,
              child: ErrorMessage(
                message: userMessage(linked.error!),
                onRetry: () => setState(() => _linked = _loadVault()),
              ),
            ),
          ),
        );
      }
      final vault = linked.data;
      if (vault == null) {
        return VaultLocationPage(
          controller: _controller,
          onClose: widget.onClose,
          repositoryPath: widget.repositoryPath,
          submodules: widget.submodules,
          onCreateRepository: widget.onCreateRepository,
          loadRepositories: widget.loadRepositories,
          scanGateway: widget.vaultGateway,
          templateGateway: widget.vaultGateway,
          onRules: () => setState(() => _linked = _loadVault()),
        );
      }
      return VaultSettingsPage(
        projectId: widget.projectId,
        gateway: widget.vaultGateway,
        onClose: widget.onClose,
        onRemove: (replace) => _remove(vault, replace),
        onRules: () => context.push('/projects/vault/rules'),
        loadAgents: () => _vaultFeedAgents(widget.chatGateway),
        loadSessions: () => _vaultFeedSessions(widget.chatGateway),
        onOpenChat: (session, prompt, baseline) =>
            _openVaultFeedChat(context, session, prompt, baseline),
      );
    },
  );
}

void _openConfiguration(BuildContext context) {
  final route = GoRouter.of(
    context,
  ).routerDelegate.currentConfiguration.lastOrNull?.route;
  if (route?.path != '/projects/config') {
    context.push('/projects/config');
  }
}

void _openSession(BuildContext context, String id) => context.push(
  Uri(path: '/projects/chat', queryParameters: {'session': id}).toString(),
);

Future<List<ChatSessionSummary>> _projectSessions(
  CoreChatGateway chatGateway,
  String? projectId,
) async {
  if (projectId == null) return [];
  try {
    return await chatGateway.sessions('');
  } catch (_) {
    return [];
  }
}

Future<void> _showProjectSearch(
  BuildContext context,
  ProjectConfigController config,
  CoreChatGateway chatGateway,
  VoidCallback toggleTheme, [
  bool? dark,
]) async {
  final projectId = config.activeProjectId;
  final sessions = await _projectSessions(chatGateway, projectId);
  if (!context.mounted || config.activeProjectId != projectId) return;
  final isDark = dark ?? Theme.of(context).brightness == Brightness.dark;
  final colors = isDark ? ChatColors.dark : ChatColors.light;
  await showDialog<void>(
    context: context,
    barrierColor: colors.searchScrim,
    builder: (_) => Theme(
      data: chatTheme(dark: isDark),
      child: ChatSearchDialog(
        sessions: sessions,
        onOpen: (id) => _openSession(context, id),
        colors: colors,
        actions: {
          if (projectId != null)
            'Nueva sesión': () => context.push('/projects/chat?new=1'),
          'Cambiar tema': toggleTheme,
          'Ir a la vista general': () => context.go('/projects/overview'),
          'Ir a configuración': () => context.push('/projects/config'),
          'Todos los proyectos': () => context.go('/projects'),
        },
      ),
    ),
  );
}

Future<OverviewData> _overviewData(
  BuildContext context,
  CoreChatGateway gateway,
) async {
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
        (
          title: agent.name,
          detail: switch (agent.status) {
            'available' => agent.enabled ? 'Disponible' : 'Desactivado',
            'not_installed' => 'No instalado',
            _ => 'No disponible',
          },
          open: null,
        ),
    ],
    usage: [
      for (final limit in await usage)
        (
          agent: agentName(limit.agent),
          group:
              limit.model ??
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
        (
          title: session.title,
          detail:
              '${agentName(session.choice.agent)}${session.running ? ' · respondiendo' : ''}',
          open: () {
            if (context.mounted) {
              context.push(
                Uri(
                  path: '/projects/chat',
                  queryParameters: {'session': session.id},
                ).toString(),
              );
            }
          },
        ),
    ],
  );
}

const _chatSidebarMinWidth =
    ChatLayout.sidebarWidth + ChatLayout.conversationMinWidth;

class _WorkspaceSession extends StatefulWidget {
  const _WorkspaceSession({
    super.key,
    required this.repository,
    required this.projectConfig,
    required this.chatGateway,
    required this.vaultGateway,
    required this.path,
    required this.activePage,
    required this.footer,
    required this.onUnauthenticated,
    required this.child,
  });

  final ProjectRepository repository;
  final ProjectConfigRepository projectConfig;
  final CoreChatGateway chatGateway;
  final CoreVaultGateway vaultGateway;
  final String path;
  final LocalKey activePage;
  final Widget footer;
  final VoidCallback onUnauthenticated;
  final Widget child;

  @override
  State<_WorkspaceSession> createState() => _WorkspaceSessionState();
}

class _WorkspaceSessionState extends State<_WorkspaceSession> {
  late final _controller = WorkspaceController(widget.repository);
  late final _projectConfig = ProjectConfigController(widget.projectConfig);
  final _chats = <LocalKey, ChatScreenState>{};
  String? _historyProject;
  Future<List<ChatSessionSummary>>? _history;
  LocalKey? _overviewPageKey;
  String? _overviewProject;
  Future<OverviewData>? _overviewFuture;

  Future<OverviewData> _cachedOverviewData(LocalKey pageKey) {
    final projectId = _projectConfig.activeProjectId;
    if (_overviewFuture == null ||
        _overviewPageKey != pageKey ||
        _overviewProject != projectId) {
      _overviewPageKey = pageKey;
      _overviewProject = projectId;
      _overviewFuture = _overviewData(context, widget.chatGateway);
    }
    return _overviewFuture!;
  }

  ChatScreenState? get _activeChat {
    if (widget.path != '/projects/chat') return null;
    final chat = _chats[widget.activePage];
    return chat != null && chat.mounted ? chat : null;
  }

  SidebarSection get _section => switch (widget.path) {
    '/projects/overview' => SidebarSection.overview,
    '/projects/chat' => SidebarSection.chat,
    '/projects/config' => SidebarSection.configuration,
    '/projects/vault' || '/projects/vault/rules' => SidebarSection.vault,
    _ => SidebarSection.projects,
  };

  @override
  void initState() {
    super.initState();
    _controller.addListener(_workspaceChanged);
    _projectConfig.addListener(_activeProjectChanged);
    unawaited(_controller.load());
    unawaited(_projectConfig.load());
  }

  void _activeProjectChanged() {
    if (_historyProject != _projectConfig.activeProjectId) _reloadHistory();
    unawaited(
      _controller
          .setActiveUmbrellaProject(_projectConfig.activeProjectId)
          .catchError((Object error) {
            if (mounted) {
              Notice.show(context, title: userMessage(error));
            }
          }),
    );
  }

  @override
  void didUpdateWidget(covariant _WorkspaceSession oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePage != widget.activePage &&
        _section != SidebarSection.chat) {
      _reloadHistory();
    }
  }

  void _reloadHistory() {
    _historyProject = _projectConfig.activeProjectId;
    _history = _projectSessions(widget.chatGateway, _historyProject);
  }

  void _connectChat(LocalKey page, ChatScreenState chat, bool connected) {
    if (!mounted || (!connected && _chats[page] != chat)) return;
    setState(() {
      if (connected) {
        _chats[page] = chat;
      } else {
        _chats.remove(page);
      }
    });
  }

  Future<void> _editHistory(Future<void> Function(CoreChatGateway) edit) async {
    final project = _projectConfig.activeProjectId;
    try {
      await edit(widget.chatGateway);
      if (mounted && _projectConfig.activeProjectId == project) {
        setState(_reloadHistory);
      }
    } catch (_) {
      if (mounted) {
        Notice.show(
          context,
          title: 'No se pudo actualizar el historial de sesiones.',
        );
      }
    }
  }

  void _newSession() {
    if (_section == SidebarSection.chat) {
      _activeChat?.newSessionAction?.call();
    } else if (_projectConfig.activeProjectId != null) {
      context.push('/projects/chat?new=1');
    }
  }

  VoidCallback? get _searchAction => _section == SidebarSection.chat
      ? _activeChat?.searchAction
      : () => _showProjectSearch(
          context,
          _projectConfig,
          widget.chatGateway,
          _toggleTheme,
          _dark,
        );

  Widget _buildSidebar(BuildContext context) {
    final chat = _activeChat;
    final section = _section;
    final hasProject = _projectConfig.activeProjectId != null;

    void navigate(VoidCallback action) {
      if (chat == null) {
        action();
      } else {
        unawaited(chat.leaveChat(action));
      }
    }

    return FutureBuilder(
      future: _history,
      builder: (context, snapshot) => ProjectSidebar(
        selected: section,
        footer: widget.footer,
        project: ActiveProjectSidebarCard(
          controller: _projectConfig,
          onSelect: (id) =>
              navigate(() => _selectProject(context, _projectConfig, id)),
          onAdd: () => context.push('/projects/config?add=1'),
        ),
        onTheme: _toggleTheme,
        onNewSession: section == SidebarSection.chat
            ? chat?.newSessionAction
            : hasProject
            ? _newSession
            : null,
        onSearch: _searchAction,
        onOverview: () => navigate(() => context.go('/projects/overview')),
        onChat: hasProject ? () => context.push('/projects/chat') : null,
        onVault:
            hasProject &&
                (_projectConfig.configuration?.vault != null ||
                    section == SidebarSection.vault)
            ? () => context.push('/projects/vault')
            : null,
        onConfiguration: () => _openConfiguration(context),
        onProjects: () => navigate(() => context.go('/projects')),
        history: section == SidebarSection.chat
            ? chat?.sidebarHistory
            : SidebarHistory(
                sessions: [
                  if (snapshot.connectionState == ConnectionState.done)
                    for (final session in snapshot.data ?? [])
                      sidebarSession(session),
                ],
                onOpen: (id) => _openSession(context, id),
                onRename: (id, title) =>
                    _editHistory((gateway) => gateway.rename(id, title)),
                onDelete: (id) => _editHistory((gateway) => gateway.delete(id)),
              ),
      ),
    );
  }

  void _workspaceChanged() {
    final initialListingExpired = switch (_controller.state) {
      WorkspaceError(unauthenticated: true) => true,
      _ => false,
    };
    final paginatedListingExpired =
        _controller
            .projectListing(ProjectStatus.pendienteDeAgregar)
            .error
            ?.unauthenticated ==
        true;
    if (initialListingExpired || paginatedListingExpired) {
      widget.onUnauthenticated();
    }
  }

  bool? _dark;

  void _toggleTheme() => setState(() {
    _dark = !(_dark ?? Theme.of(context).brightness == Brightness.dark);
  });

  @override
  Widget build(BuildContext context) => Theme(
    data: switch (_dark) {
      true => darkAppTheme,
      false => appTheme,
      null => Theme.of(context),
    },
    child: _WorkspaceScope(
      controller: _controller,
      projectConfig: _projectConfig,
      onToggleTheme: _toggleTheme,
      connectChat: _connectChat,
      overviewData: _cachedOverviewData,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyN, control: true):
              _newSession,
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
              _searchAction?.call(),
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: WorkspaceShell(
            minWidth: _section == SidebarSection.chat
                ? _chatSidebarMinWidth
                : 0,
            sidebar: ListenableBuilder(
              listenable: Listenable.merge([
                _controller,
                _projectConfig,
                _activeChat?.sidebarChanges,
              ]),
              builder: (context, _) => _buildSidebar(context),
            ),
            child: widget.child,
          ),
        ),
      ),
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
    required this.onToggleTheme,
    required this.connectChat,
    required this.overviewData,
    required super.child,
  });

  final WorkspaceController controller;
  final ProjectConfigController projectConfig;
  final VoidCallback onToggleTheme;
  final void Function(LocalKey, ChatScreenState, bool) connectChat;
  final Future<OverviewData> Function(LocalKey) overviewData;

  static _WorkspaceScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WorkspaceScope>()!;

  static _WorkspaceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WorkspaceScope>();

  @override
  bool updateShouldNotify(_WorkspaceScope oldWidget) =>
      controller != oldWidget.controller ||
      projectConfig != oldWidget.projectConfig;
}
