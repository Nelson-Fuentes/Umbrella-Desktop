@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/project_config/application/services/project_config_controller.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/known_project.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/project_configuration.dart';
import 'package:umbrella_desktop/modules/project_config/domain/enums/schema_compatibility_status.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/project_config_screen.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/project_overview_screen.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/active_project_sidebar_card.dart';
import 'package:umbrella_desktop/shared/widgets/sidebar_navigation.dart';
import 'package:umbrella_desktop/shared/widgets/workspace_shell.dart';

import '../helpers/fake_project_config_repository.dart';
import 'golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  testWidgets('vista general del proyecto en el tema claro', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ProjectConfigController(_ConfiguredProject());
    await controller.load();
    addTearDown(controller.dispose);
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: WorkspaceShell(
          key: goldenWindowKey,
          sidebar: ProjectSidebar(
            selected: SidebarSection.overview,
            project: ActiveProjectSidebarCard(
              controller: controller,
              onAdd: () {},
              onSelect: (_) {},
            ),
            onTheme: () {},
            onNewSession: () {},
            onSearch: () {},
            onChat: () {},
            onConfiguration: () {},
            onProjects: () {},
            history: SidebarHistory(
              sessions: [
                (
                  id: 'session',
                  title: 'Plan del chat de agentes',
                  updatedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
                  running: false,
                  unread: false,
                ),
              ],
              onOpen: (_) => opened = true,
              onRename: null,
              onDelete: null,
            ),
            footer: UserMenu(
              displayName: 'Nelson',
              providerName: Future.value('GitHub'),
              onLogout: () async {},
            ),
          ),
          child: ProjectOverviewScreen(
            controller: controller,
            data: Future<OverviewData>.value((
              agents: const <OverviewRow>[
                (title: 'Claude Code', detail: 'Disponible', open: null),
                (title: 'Codex', detail: 'Disponible', open: null),
                (title: 'Antigravity', detail: 'No instalado', open: null),
              ],
              usage: const <OverviewLimit>[
                (
                  agent: 'Codex',
                  group: '',
                  label: '5 horas',
                  percent: 38.0,
                  resetAt: 1796562000,
                ),
                (
                  agent: 'Codex',
                  group: '',
                  label: 'Semanal',
                  percent: 81.0,
                  resetAt: 1796900000,
                ),
                (
                  agent: 'Claude Code',
                  group: '',
                  label: '5 horas',
                  percent: 18.0,
                  resetAt: 1796562000,
                ),
              ],
              sessions: <OverviewRow>[
                (
                  title: 'Plan del chat de agentes',
                  detail: 'Codex',
                  open: () => opened = true,
                ),
              ],
            )),
            onProjects: () {},
            onConfigure: () {},
            onChat: () {},
            onNewSession: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(goldenWindowKey),
      matchesGoldenFile('project_overview_claro.png'),
    );
    await tester.tap(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.text('Plan del chat de agentes'),
      ),
    );
    expect(opened, isTrue);
  });

  testWidgets('configuración mantiene las pestañas en el tema claro', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ProjectConfigController(_ConfiguredProject());
    await controller.load();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: goldenWindowKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appTheme,
          home: WorkspaceShell(
            sidebar: ProjectSidebar(
              selected: SidebarSection.configuration,
              onOverview: () {},
              onChat: () {},
              onProjects: () {},
              project: ActiveProjectSidebarCard(
                controller: controller,
                onAdd: () {},
                onSelect: (_) {},
              ),
            ),
            child: ProjectConfigScreen(
              controller: controller,
              owner: 'umbrella-projects',
              onProjectAdded: () {},
              onCancelSetup: () {},
              onBack: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProjectSidebar), findsOneWidget);
    expect(
      find.widgetWithText(SidebarNavItem, 'Vista general'),
      findsOneWidget,
    );
    expect(find.widgetWithText(SidebarNavItem, 'Chat'), findsOneWidget);
    expect(
      find.widgetWithText(SidebarNavItem, 'Configuración'),
      findsOneWidget,
    );
    expect(find.byTooltip('Agregar proyecto'), findsOneWidget);
    await expectLater(
      find.byKey(goldenWindowKey),
      matchesGoldenFile('project_configuration_claro.png'),
    );
    await tester.tap(find.byTooltip('Submódulos'));
    await tester.pumpAndSettle();
    expect(find.text('Umbrella-Core'), findsOneWidget);
  });
}

class _ConfiguredProject extends FakeProjectConfigRepository {
  @override
  Future<KnownProjects> listKnownProjects() async => (
    projects: const [
      KnownProject(
        id: 'project',
        owner: 'umbrella-projects',
        name: 'Umbrella-Specification',
      ),
    ],
    activeProjectId: 'project',
  );

  @override
  Future<LoadedProjectConfiguration> loadProjectConfiguration(
    String id,
  ) async => (
    configuration: const ProjectConfiguration(
      schemaVersion: 2,
      specsRepository: RepositoryRef(
        'umbrella-projects',
        'Umbrella-Specification',
        isPrivate: true,
      ),
      vaultRepository: RepositoryRef(
        'umbrella-projects',
        'Umbrella-Vault',
        isPrivate: true,
      ),
      submodules: [
        (name: 'Umbrella-Core', path: 'Umbrella-Core', url: null),
        (name: 'Umbrella-Desktop', path: 'Umbrella-Desktop', url: null),
      ],
    ),
    compatibility: SchemaCompatibilityStatus.upToDate,
    currentSchemaVersion: 2,
  );
}
