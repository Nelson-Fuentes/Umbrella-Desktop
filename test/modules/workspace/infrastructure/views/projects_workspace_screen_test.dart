import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/workspace_controller.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/availability.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/domain/repositories/project_repository.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_card.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/sidebar.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_tile.dart';
import 'package:umbrella_desktop/shared/widgets/project_list_card.dart';

import '../../../../helpers/fake_project_repository.dart';

void main() {
  testWidgets('project list card wraps its actions at narrow widths', (
    tester,
  ) async {
    const title = 'Proyecto con un título largo que puede ocupar varias líneas';
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 240,
            child: ProjectListCard(
              title: title,
              detail: 'umbrella',
              actions: [
                ProjectListCardAction(
                  tooltip: 'Configurar',
                  icon: Icons.settings_outlined,
                  onPressed: () {},
                  filled: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final card = tester.getRect(find.byType(ProjectListCard));
    final action = tester.getRect(find.byTooltip('Configurar'));
    expect(
      action.top,
      greaterThan(tester.getBottomLeft(find.text('umbrella')).dy),
    );
    expect(action.right, closeTo(card.right - 12, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sidebar collapses groups and logs out', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var signedOut = false;
    final project = Project(
      'PVT_test',
      'Proyecto de prueba',
      '',
      DateTime.utc(2026),
      ProjectStatus.pendienteDeAgregar,
      owner: 'umbrella',
      number: 1,
      visibility: ProjectVisibility.publico,
      htmlUrl: 'https://github.com/users/umbrella/projects/1',
      availability: Availability.disponible,
    );
    final controller = WorkspaceController(
      FakeProjectRepository(
        () async => [
          ProjectGroup('group', 'Grupo', [project]),
        ],
      ),
    );
    addTearDown(controller.dispose);

    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: _workspaceNavigation(
          ProjectsWorkspaceScreen(
            controller: controller,
            footer: UserMenu(
              displayName: 'Alex',
              providerName: Future.value('Proveedor de prueba'),
              onLogout: () async {
                signedOut = true;
              },
            ),
            onProjects: () {},
            onConfigureProject: (_) {},
            currentUserLogin: 'umbrella',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('vía Proveedor de prueba'), findsOneWidget);

    final semantics = tester.ensureSemantics();
    for (final label in [
      'Artefactos',
      'Plugins',
      'Más',
      'Buscar',
      'Nuevo proyecto',
      'Ver documentación',
    ]) {
      expect(find.text(label), findsNothing);
    }
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Grupo')),
      isSemantics(label: 'Grupo', isButton: true, hasTapAction: true),
    );
    semantics.dispose();

    expect(find.byType(ProjectTile), findsOneWidget);
    await tester.tap(find.text('GRUPO'));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectTile), findsNothing);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(signedOut, isTrue);
  });

  testWidgets('a pending sidebar project is a label without a tap action', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Project project(String id, String title) => Project(
      id,
      title,
      '',
      DateTime.utc(2026),
      ProjectStatus.pendienteDeAgregar,
      owner: 'umbrella',
      number: 1,
      visibility: ProjectVisibility.publico,
      htmlUrl: 'https://github.com/users/umbrella/projects/1',
      availability: Availability.disponible,
    );

    final selected = project('PVT_selected', 'Proyecto elegido');
    final other = project('PVT_other', 'Otro proyecto');
    final controller = WorkspaceController(
      FakeProjectRepository(
        () async => [
          ProjectGroup('first', 'Primer grupo', [other]),
          ProjectGroup('second', 'Segundo grupo', [selected]),
        ],
      ),
    );
    addTearDown(controller.dispose);

    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: _workspaceNavigation(
          ProjectsWorkspaceScreen(
            controller: controller,
            footer: const SizedBox.shrink(),
            onProjects: () {},
            onConfigureProject: (_) {},
            currentUserLogin: 'umbrella',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final cards = find.byType(ProjectCard);
    expect(cards, findsNWidgets(2));

    await tester.enterText(find.byType(TextField), other.title);
    await tester.pumpAndSettle();
    final pendingTile = find.widgetWithText(ProjectTile, selected.title);
    expect(pendingTile, findsOneWidget);
    expect(
      find.descendant(of: pendingTile, matching: find.byType(InkWell)),
      findsNothing,
    );

    final search = tester.widget<TextField>(find.byType(TextField));
    expect(search.controller!.text, other.title);
    expect(cards, findsOneWidget);
  });

  for (final pageFails in [false, true]) {
    testWidgets(
      'keeps pending sidebar labels beyond the loaded page (error: $pageFails)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 650));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final target = _pendingProject(20);
        final firstPage = List.generate(12, _pendingProject);
        final repository = _PaginatedProjects(
          target,
          firstPage,
          pageFails: pageFails,
        );
        final controller = WorkspaceController(repository);
        addTearDown(controller.dispose);
        await controller.load();
        await tester.pumpWidget(
          MaterialApp(
            home: _workspaceNavigation(
              ProjectsWorkspaceScreen(
                controller: controller,
                footer: const SizedBox.shrink(),
                onProjects: () {},
                onConfigureProject: (_) {},
                currentUserLogin: 'umbrella',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final search = find.byType(TextField);
        if (pageFails) {
          await controller.loadMoreProjects(ProjectStatus.pendienteDeAgregar);
          await tester.pumpAndSettle();
          expect(
            controller.projectListing(ProjectStatus.pendienteDeAgregar).error,
            isNotNull,
          );
        } else {
          await tester.enterText(search, 'sin coincidencias');
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pumpAndSettle();
        }

        final card = find.byWidgetPredicate(
          (widget) =>
              widget is ProjectCard && widget.project.nodeId == target.nodeId,
        );
        final tile = find.widgetWithText(ProjectTile, target.title);
        expect(card, findsNothing);
        expect(tile, findsOneWidget);
        expect(repository.nextPageRequests, pageFails ? 1 : 0);
      },
    );
  }

  testWidgets(
    'verifies permissions and opens setup while the project remains pending',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Project makeProject(ProjectStatus status) => Project(
        'PVT_test',
        'Proyecto de prueba',
        '',
        DateTime.utc(2026),
        status,
        owner: 'umbrella',
        number: 1,
        visibility: ProjectVisibility.publico,
        htmlUrl: 'https://github.com/users/umbrella/projects/1',
        availability: Availability.disponible,
        addedAt: status == ProjectStatus.agregado ? DateTime.utc(2026) : null,
      );

      final project = makeProject(ProjectStatus.pendienteDeAgregar);
      Project? configured;
      var previewCalls = 0;
      var addCalls = 0;
      final repository = FakeProjectRepository(
        () async => [
          ProjectGroup('group', 'Grupo', [project]),
        ],
        onPreviewAddProject: (id) async {
          expect(id, project.nodeId);
          expect(project.status, ProjectStatus.pendienteDeAgregar);
          previewCalls++;
          return project;
        },
        onAddProject: (id) async {
          expect(id, project.nodeId);
          addCalls++;
          return makeProject(ProjectStatus.agregado);
        },
      );
      final controller = WorkspaceController(repository);
      addTearDown(controller.dispose);

      await controller.load();
      await tester.pumpWidget(
        MaterialApp(
          home: _workspaceNavigation(
            ProjectsWorkspaceScreen(
              controller: controller,
              footer: const SizedBox.shrink(),
              onProjects: () {},
              onConfigureProject: (project) => configured = project,
              currentUserLogin: 'umbrella',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final card = find.byType(ProjectCard);
      expect(card, findsOneWidget);
      expect(find.byTooltip('Quitar'), findsNothing);

      final add = find.byTooltip('Agregar a Umbrella');
      final github = find.byTooltip('Abrir ${project.title} en GitHub');
      expect(tester.getSize(add), const Size.square(36));
      expect(tester.getSize(github), const Size.square(36));
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(previewCalls, 1);
      expect(
        find.text(
          'Confirma que quieres registrar este proyecto de GitHub en Umbrella.',
        ),
        findsNothing,
      );
      expect(addCalls, 0);
      expect(configured, same(project));
      expect(card, findsOneWidget);
      expect(
        controller.projectListing(ProjectStatus.pendienteDeAgregar).items,
        [project],
      );
    },
  );
  testWidgets(
    'crear en GitHub abre el mismo asistente y conserva el pendiente',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final project = _pendingProject(9);
      var created = false;
      Project? configured;
      final repository = FakeProjectRepository(
        () async => [
          if (created) ProjectGroup('pending', 'Pendientes', [project]),
        ],
        onCreateProject: (title, owner) async {
          expect(title, 'Proyecto nuevo');
          expect(owner, 'umbrella');
          created = true;
          return project;
        },
        onPreviewAddProject: (id) async {
          expect(id, project.nodeId);
          return project;
        },
      );
      final controller = WorkspaceController(repository);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        MaterialApp(
          home: _workspaceNavigation(
            ProjectsWorkspaceScreen(
              controller: controller,
              footer: const SizedBox.shrink(),
              onProjects: () {},
              onConfigureProject: (project) => configured = project,
              currentUserLogin: 'umbrella',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Crear proyecto nuevo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título'),
        'Proyecto nuevo',
      );
      await tester.tap(find.byTooltip('Crear'));
      await tester.pumpAndSettle();
      expect(configured, same(project));
      expect(
        controller.projectListing(ProjectStatus.pendienteDeAgregar).items,
        [project],
      );
    },
  );
}

Project _pendingProject(int number) => Project(
  'PVT_$number',
  'Proyecto $number',
  '',
  DateTime.utc(2026),
  ProjectStatus.pendienteDeAgregar,
  owner: 'umbrella',
  number: number,
  visibility: ProjectVisibility.publico,
  htmlUrl: 'https://github.com/users/umbrella/projects/$number',
  availability: Availability.disponible,
);

class _PaginatedProjects extends FakeProjectRepository {
  _PaginatedProjects(this.target, this.firstPage, {required this.pageFails})
    : super(
        () async => [
          ProjectGroup('pending', 'Pendientes', [target]),
        ],
      );

  final Project target;
  final List<Project> firstPage;
  final bool pageFails;
  int nextPageRequests = 0;

  @override
  Future<ProjectPage> listProjects(
    ProjectStatus group, {
    String? umbrellaProjectId,
    String? cursor,
    String? searchTerm,
  }) async {
    if (group != ProjectStatus.pendienteDeAgregar || searchTerm != null) {
      return (items: const <Project>[], nextCursor: null, hasMore: false);
    }
    if (cursor == null) {
      return (items: firstPage, nextCursor: 'next', hasMore: true);
    }
    nextPageRequests++;
    if (pageFails) throw StateError('Error de paginación');
    return (items: [target], nextCursor: null, hasMore: false);
  }
}

Widget _workspaceNavigation(Widget child) => SidebarProjectNavigation(
  onHome: () {},
  activeProject: const SizedBox.shrink(),
  child: child,
);
