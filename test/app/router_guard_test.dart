import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/app/router.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/chat_screen.dart';
import 'package:umbrella_desktop/modules/authentication/application/ports/url_launcher_port.dart';
import 'package:umbrella_desktop/modules/authentication/application/services/auth_controller.dart';
import 'package:umbrella_desktop/modules/authentication/application/services/login_controller.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/auth_status.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/datasources/core_auth_datasource.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/repositories/core_auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/login_screen.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/known_project.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/project_configuration.dart';
import 'package:umbrella_desktop/modules/project_config/domain/enums/schema_compatibility_status.dart';
import 'package:umbrella_desktop/modules/project_config/domain/repositories/project_config_repository.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/dialogs/remove_known_project_dialog.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/project_config_screen.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/project_overview_screen.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/active_project_sidebar_card.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/known_projects_section.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/availability.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_card.dart';
import 'package:umbrella_desktop/shared/widgets/project_list_card.dart';
import 'package:umbrella_desktop/shared/widgets/sidebar_navigation.dart';
import 'package:umbrella_desktop/shared/widgets/status_chip.dart';
import 'package:umbrella_desktop/src/rust/api/authentication.dart' as wire;

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_project_config_repository.dart';
import '../helpers/fake_project_repository.dart';
import '../helpers/pump_app.dart';

void main() {
  testWidgets('removes known projects and refreshes the workspace', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakeAuthRepository()
      ..session = AuthSession(
        id: 'session',
        user: const AuthUser(
          id: 'user',
          displayName: 'Octocat',
          login: 'octocat',
          providerId: 'github',
        ),
        createdAt: DateTime.utc(2026),
      );
    addTearDown(repository.events.close);
    final auth = AuthController(repository);
    final login = LoginController(repository, _NoBrowser(), (_) {});
    addTearDown(auth.dispose);
    addTearDown(login.dispose);
    final config = _SwitchableProjects();
    final boards = FakeProjectRepository(
      () async => [
        ProjectGroup('pending', 'Pendientes', [
          for (final id in ['first', 'second'])
            if (!config._projects.any((project) => project.id == id))
              Project(
                id,
                'Tablero $id',
                '',
                DateTime.utc(2026),
                ProjectStatus.pendienteDeAgregar,
                owner: 'octocat',
                number: 1,
                visibility: ProjectVisibility.publico,
                htmlUrl: 'https://github.com/users/octocat/projects/1',
                availability: Availability.disponible,
              ),
        ]),
      ],
    );
    final router = createRouter(auth, login, boards, projectConfig: config);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    Future<void> openRemoval(String name) async {
      final entry = find.widgetWithText(ProjectListCard, name);
      final removal = find.descendant(
        of: entry,
        matching: find.byTooltip('Quitar de Umbrella'),
      );
      expect(removal, findsOneWidget);
      await tester.ensureVisible(removal);
      await tester.tap(removal);
      await tester.pumpAndSettle();
    }

    final dialog = find.byType(RemoveKnownProjectDialog);
    Finder dialogText(String text) =>
        find.descendant(of: dialog, matching: find.text(text));

    Future<void> confirmRemoval() async {
      final confirm = find.descendant(
        of: dialog,
        matching: find.widgetWithText(TextButton, 'Quitar de Umbrella'),
      );
      expect(confirm, findsOneWidget);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm.hitTestable());
      await tester.pumpAndSettle();
    }

    await openRemoval('second');
    expect(find.textContaining('.umbrella/config.json'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(config.removalAttempts, 0);
    expect(find.widgetWithText(InkWell, 'second'), findsOneWidget);

    config.rejectRemoval = true;
    await openRemoval('second');
    await confirmRemoval();
    expect(dialog, findsOneWidget);
    expect(config.removalAttempts, 1);
    expect(
      dialogText('No pudimos quitar el proyecto. Vuelve a intentarlo.'),
      findsOneWidget,
    );
    expect(config._activeId, 'first');
    expect(config._projects, hasLength(2));

    config.rejectRemoval = false;
    await confirmRemoval();
    expect(dialog, findsNothing);
    expect(config.removalAttempts, 2);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/projects');
    expect(find.widgetWithText(InkWell, 'second'), findsNothing);
    expect(find.widgetWithText(ProjectCard, 'Tablero second'), findsOneWidget);
    expect(config._activeId, 'first');

    await openRemoval('first');
    await confirmRemoval();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/projects');
    expect(find.widgetWithText(InkWell, 'first'), findsNothing);
    expect(find.text('Sin proyecto activo'), findsOneWidget);
    expect(find.widgetWithText(ProjectCard, 'Tablero first'), findsOneWidget);
  });

  testWidgets(
    'lists known repositories, shares selection and restores it on restart',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = FakeAuthRepository()
        ..session = AuthSession(
          id: 'session',
          user: const AuthUser(
            id: 'user',
            displayName: 'Octocat',
            login: 'octocat',
            providerId: 'github',
          ),
          createdAt: DateTime.utc(2026),
        );
      addTearDown(repository.events.close);
      final auth = AuthController(repository);
      final login = LoginController(repository, _NoBrowser(), (_) {});
      addTearDown(auth.dispose);
      addTearDown(login.dispose);

      final config = _SwitchableProjects();
      final boards = _ScopedBoards();
      final router = createRouter(auth, login, boards, projectConfig: config);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final sidebar = tester.element(find.byType(ProjectSidebar));
      expect(find.text('Buscar'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.labelText,
        'Busca un proyecto agregado o pendiente…',
      );

      Finder entry(String title) => find.descendant(
        of: find.byType(KnownProjectsSection),
        matching: find.widgetWithText(InkWell, title),
      );
      Finder activeCard(String title) => find.descendant(
        of: entry(title),
        matching: find.widgetWithText(StatusChip, 'Activo'),
      );
      Finder screenAction(Type screen, String tooltip) => find.descendant(
        of: find.byType(screen),
        matching: find.byTooltip(tooltip),
      );
      String activeRoute() =>
          router.routerDelegate.currentConfiguration.last.route.path;
      final overviewConfiguration = screenAction(
        ProjectOverviewScreen,
        'Configuración',
      );
      final configurationBack = screenAction(ProjectConfigScreen, 'Volver');
      final chatBack = screenAction(ChatScreen, 'Volver');
      final openChat = screenAction(ProjectOverviewScreen, 'Abrir chat →');

      Future<void> tapAction(Finder action) async {
        expect(action, findsOneWidget);
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        final visibleAction = action.hitTestable();
        expect(visibleAction, findsOneWidget);
        await tester.tap(visibleAction);
        await tester.pumpAndSettle();
      }

      void expectSelection(String title) {
        expect(
          find.descendant(
            of: find.byType(ActiveProjectSidebarCard),
            matching: find.text(title),
          ),
          findsOneWidget,
        );
      }

      expectSelection('first');
      expect(entry('second'), findsOneWidget);
      expect(activeCard('first'), findsOneWidget);
      expect(find.text('Tablero registrado'), findsNothing);
      expect(
        find.widgetWithText(ProjectCard, 'Pendiente first'),
        findsOneWidget,
      );
      final added = find.widgetWithText(ProjectListCard, 'first');
      final pending = find.widgetWithText(ProjectListCard, 'Pendiente first');
      expect(tester.getSize(added).width, tester.getSize(pending).width);
      for (final (card, active) in [(added, true), (pending, false)]) {
        final surface = tester.widget<Material>(
          find.descendant(of: card, matching: find.byType(Material)).first,
        );
        final context = tester.element(card);
        expect(
          surface.color,
          active ? context.palette.selected : context.brand.surface,
        );
      }

      await tester.enterText(find.byType(TextField), 'OCTOCAT/SECOND');
      await tester.pumpAndSettle();
      expect(entry('first'), findsNothing);
      expect(entry('second'), findsOneWidget);

      await tapAction(entry('second'));
      expect(tester.element(find.byType(ProjectSidebar)), same(sidebar));
      expect(activeRoute(), '/projects/overview');
      expect(openChat, findsOneWidget);
      await tapAction(overviewConfiguration);
      expect(activeRoute(), '/projects/config');
      expect(find.byType(ProjectConfigScreen), findsOneWidget);
      expectSelection('second');
      expect(boards.scopes.last, 'second');

      await tapAction(configurationBack);
      expect(activeRoute(), '/projects/overview');
      expect(openChat, findsOneWidget);
      await tapAction(openChat);
      expect(activeRoute(), '/projects/chat');
      await tapAction(chatBack);
      expect(activeRoute(), '/projects/overview');
      expect(openChat, findsOneWidget);
      router.go('/projects/chat');
      await tester.pumpAndSettle();
      await tapAction(chatBack);
      expect(activeRoute(), '/projects/overview');
      expect(openChat, findsOneWidget);
      await tapAction(openChat);
      await tapAction(
        find.widgetWithText(SidebarNavItem, 'Todos los proyectos'),
      );
      expect(entry('first'), findsOneWidget);
      await tapAction(entry('first'));
      expect(activeRoute(), '/projects/overview');
      expect(boards.scopes.last, 'first');
      router.go('/projects/config');
      await tester.pumpAndSettle();
      await tapAction(configurationBack);
      expect(activeRoute(), '/projects/overview');
      expect(openChat, findsOneWidget);

      await tester.tap(find.byTooltip('Cambiar de proyecto'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'first'));
      await tester.pumpAndSettle();
      expect(activeRoute(), '/projects/overview');
      await tapAction(find.widgetWithText(SidebarNavItem, 'Configuración'));
      expect(activeRoute(), '/projects/config');
      expectSelection('first');

      final screen = tester.widget<ProjectConfigScreen>(
        find.byType(ProjectConfigScreen),
      );
      expect(
        await screen.controller.confirmSetup(
          const ProjectConfiguration(
            schemaVersion: 1,
            specsRepository: RepositoryRef(
              'team',
              'new-specs',
              isPrivate: true,
            ),
          ),
          null,
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      expectSelection('new-specs');

      router.go('/projects');
      await tester.pumpAndSettle();
      expect(entry('new-specs'), findsOneWidget);
      expect(activeCard('new-specs'), findsOneWidget);

      final restarted = createRouter(
        auth,
        login,
        boards,
        projectConfig: config,
      );
      addTearDown(restarted.dispose);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(MaterialApp.router(routerConfig: restarted));
      await tester.pumpAndSettle();
      expectSelection('new-specs');
      expect(activeCard('new-specs'), findsOneWidget);
      expect(find.text('Tablero registrado'), findsNothing);
    },
  );

  test('applies every row of the auth redirect table', () {
    const paths = ['/splash', '/login', '/', '/projects/id', '/protected'];
    const expected = {
      AuthStatus.unknown: [null, '/splash', '/splash', '/splash', '/splash'],
      AuthStatus.unauthenticated: [
        '/login',
        null,
        '/login',
        '/login',
        '/login',
      ],
      AuthStatus.authenticated: ['/projects', '/projects', null, null, null],
    };
    for (final entry in expected.entries) {
      for (var i = 0; i < paths.length; i++) {
        expect(authRedirect(entry.key, paths[i]), entry.value[i]);
      }
    }
  });

  const failureMessages = {
    'denied': 'El inicio de sesión no se completó',
    'expired': 'El código expiró',
    'provider_unavailable': 'No pudimos conectar con GitHub',
    'secure_storage_unavailable':
        'No pudimos guardar la sesión. Desbloquea el almacén seguro e inténtalo de nuevo.',
    'missing_github_client_id':
        'Configura UMBRELLA_GITHUB_CLIENT_ID para iniciar sesión con GitHub.',
  };
  for (final entry in failureMessages.entries) {
    testWidgets('${entry.key} leaves the guarded app on login', (tester) async {
      final core = _FailingCore(entry.key);
      await pumpApp(
        tester,
        overrides: [
          authRepositoryProvider.overrideWithValue(CoreAuthRepository(core)),
          urlLauncherProvider.overrideWithValue(_NoBrowser()),
        ],
      );
      final router = ProviderScope.containerOf(
        tester.element(find.byType(LoginScreen)),
      ).read(routerProvider);
      final delegate = router.routerDelegate;
      final visited = <String>[];
      delegate.addListener(
        () => visited.add(delegate.currentConfiguration.uri.path),
      );

      await tester.tap(find.text('Continuar con GitHub'));
      await tester.pumpAndSettle();
      if (entry.key != 'missing_github_client_id') {
        expect(find.text('Inicio de sesión simulado'), findsOneWidget);
        expect(find.text('TEST-CODE'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(core.pollCount, 0);
        final simulate = find.widgetWithText(
          FilledButton,
          'Simular autorización',
        );
        await tester.ensureVisible(simulate);
        await tester.pumpAndSettle();
        await tester.tap(simulate.hitTestable());
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(core.pollCount, 1);
      } else {
        expect(core.pollCount, 0);
        expect(find.widgetWithText(FilledButton, 'Abrir GitHub'), findsNothing);
      }
      expect(delegate.currentConfiguration.uri.path, '/login');
      expect(find.text(entry.value), findsOneWidget);

      router.go('/');
      await tester.pumpAndSettle();
      expect(delegate.currentConfiguration.uri.path, '/login');
      expect(visited, isNot(contains('/')));
      expect(find.text(entry.value), findsOneWidget);
      expect(core.currentCount, 0);
    });
  }

  testWidgets(
    'restores into the protected route and returns to login after expiry',
    (tester) async {
      final repository = FakeAuthRepository()
        ..session = AuthSession(
          id: 'session',
          user: const AuthUser(
            id: 'user',
            displayName: 'Octocat',
            login: 'octocat',
            providerId: 'github',
          ),
          createdAt: DateTime.utc(2026),
        );
      addTearDown(repository.events.close);
      await pumpApp(
        tester,
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          projectRepositoryProvider.overrideWithValue(
            FakeProjectRepository(() async => []),
          ),
          projectConfigRepositoryProvider.overrideWithValue(
            FakeProjectConfigRepository(),
          ),
        ],
      );
      final projectsScreen = find.byType(ProjectsWorkspaceScreen);
      expect(projectsScreen, findsOneWidget);
      final router = ProviderScope.containerOf(
        tester.element(projectsScreen),
      ).read(routerProvider);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/projects');
      expect(repository.restoreCount, 1);
      expect(repository.currentCount, greaterThan(0));
      repository.session = null;
      repository.events.add(const SessionExpired());
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Tu sesión expiró, vuelve a iniciar sesión'),
        findsOneWidget,
      );
    },
  );
}

class _SwitchableProjects extends FakeProjectConfigRepository {
  final _projects = [
    const KnownProject(id: 'first', owner: 'octocat', name: 'first'),
    const KnownProject(id: 'second', owner: 'octocat', name: 'second'),
  ];
  ProjectConfiguration? _newConfiguration;

  String? _activeId = 'first';
  int removalAttempts = 0;
  bool rejectRemoval = false;

  @override
  Future<void> removeKnownProject(String id) async {
    removalAttempts++;
    if (rejectRemoval) throw const ProjectConfigFailure('Error de SQLite');
    _projects.removeWhere((project) => project.id == id);
    if (_activeId == id) _activeId = null;
  }

  @override
  Future<KnownProjects> listKnownProjects() async =>
      (projects: List.of(_projects), activeProjectId: _activeId);

  @override
  Future<LoadedProjectConfiguration> loadProjectConfiguration(
    String id,
  ) async => (
    configuration: id == 'new-specs' ? _newConfiguration : null,
    compatibility: id == 'new-specs'
        ? SchemaCompatibilityStatus.upToDate
        : SchemaCompatibilityStatus.unconfigured,
    currentSchemaVersion: 1,
  );

  @override
  Future<ProjectChange> switchActiveProject(String id) async {
    _activeId = id;
    return (
      project: _projects.singleWhere((project) => project.id == id),
      configuration: null,
      compatibility: SchemaCompatibilityStatus.unconfigured,
      localSyncWarning: null,
    );
  }

  @override
  Future<ProjectChange> confirmSetup(
    ProjectConfiguration draft,
    String? path, {
    String? githubProjectNodeId,
  }) async {
    final specs = draft.specsRepository;
    final project = KnownProject(
      id: specs.name,
      owner: specs.owner,
      name: specs.name,
    );
    _projects.insert(0, project);
    _activeId = project.id;
    _newConfiguration = draft;
    return (
      project: project,
      configuration: draft,
      compatibility: SchemaCompatibilityStatus.upToDate,
      localSyncWarning: null,
    );
  }
}

class _ScopedBoards extends FakeProjectRepository {
  _ScopedBoards() : super(() async => []);

  final scopes = <String?>[];

  Project _board(String title, ProjectStatus status) => Project(
    title,
    title,
    '',
    DateTime.utc(2026),
    status,
    owner: 'octocat',
    number: 1,
    visibility: ProjectVisibility.publico,
    htmlUrl: 'https://github.com/users/octocat/projects/1',
    availability: Availability.disponible,
  );

  @override
  Future<List<ProjectGroup>> listProjectGroups({
    String? umbrellaProjectId,
  }) async {
    scopes.add(umbrellaProjectId);
    return [
      ProjectGroup('boards', 'Tableros', [
        _board('Tablero registrado', ProjectStatus.agregado),
        _board(
          'Pendiente $umbrellaProjectId',
          ProjectStatus.pendienteDeAgregar,
        ),
      ]),
    ];
  }

  @override
  Future<({List<Project> items, String? nextCursor, bool hasMore})>
  listProjects(
    ProjectStatus group, {
    String? umbrellaProjectId,
    String? cursor,
    String? searchTerm,
  }) async {
    final groups = await listProjectGroups(
      umbrellaProjectId: umbrellaProjectId,
    );
    return (
      items: [
        for (final board in groups.single.projects)
          if (board.status == group &&
              board.title.toLowerCase().contains(searchTerm ?? ''))
            board,
      ],
      nextCursor: null,
      hasMore: false,
    );
  }
}

class _NoBrowser implements UrlLauncherPort {
  @override
  Future<bool> open(Uri uri) async =>
      fail('Unexpected browser launch for $uri');
}

class _FailingCore extends CoreAuthDatasource {
  _FailingCore(this.reason);

  final String reason;
  int pollCount = 0;
  int currentCount = 0;

  @override
  Future<List<wire.ProviderView>> listProviders() async => const [
    wire.ProviderView(id: 'github', displayName: 'GitHub'),
  ];

  @override
  Future<wire.LoginChallengeView> beginLogin(String providerId) async {
    if (reason == 'missing_github_client_id') {
      throw AnyhowException(reason);
    }
    return const wire.LoginChallengeView(
      attemptId: 'attempt',
      kind: 'device_code',
      userCode: 'TEST-CODE',
      expiresInSecs: 300,
      pollIntervalSecs: 1,
    );
  }

  @override
  Future<wire.PollOutcomeView> pollLogin(String attemptId) async {
    pollCount++;
    return wire.PollOutcomeView(kind: 'failed', reason: reason);
  }

  @override
  Future<wire.SessionView?> restoreSession() async => null;

  @override
  Future<wire.SessionView?> currentSession() async {
    currentCount++;
    return null;
  }

  @override
  Stream<wire.SessionEventView> sessionEvents() => const Stream.empty();
}
