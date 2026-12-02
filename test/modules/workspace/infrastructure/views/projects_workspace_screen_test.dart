import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/workspace_controller.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/config_item.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/availability.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/domain/repositories/project_repository.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/remove_project_dialog.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_card.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_tile.dart';

import '../../../../helpers/fake_project_repository.dart';

void main() {
  testWidgets('sidebar collapses groups, focuses search and logs out', (
    tester,
  ) async {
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
        () async => [ProjectGroup('group', 'Grupo', [project])],
      ),
    );
    addTearDown(controller.dispose);

    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectsWorkspaceScreen(
          controller: controller,
          footer: UserMenu(
            displayName: 'Alex',
            providerName: Future.value('Proveedor de prueba'),
            onLogout: () async {
              signedOut = true;
            },
          ),
          onProjects: () {},
          currentUserLogin: 'umbrella',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('vía Proveedor de prueba'), findsOneWidget);

    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Artefactos')),
      isSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Grupo')),
      isSemantics(label: 'Grupo', isButton: true, hasTapAction: true),
    );
    semantics.dispose();

    expect(find.byType(ProjectTile), findsOneWidget);
    await tester.tap(find.text('GRUPO'));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectTile), findsNothing);

    await tester.tap(find.text('Buscar'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
      isTrue,
    );

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(signedOut, isTrue);
  });

  testWidgets('selecting a sidebar project searches by title', (tester) async {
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
      FakeProjectRepository(() async => [
        ProjectGroup('first', 'Primer grupo', [other]),
        ProjectGroup('second', 'Segundo grupo', [selected]),
      ]),
    );
    addTearDown(controller.dispose);

    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectsWorkspaceScreen(
          controller: controller,
          footer: const SizedBox.shrink(),
          onProjects: () {},
          currentUserLogin: 'umbrella',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final cards = find.byType(ProjectCard);
    expect(cards, findsNWidgets(2));

    await tester.tap(find.widgetWithText(ProjectTile, selected.title));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    final search = tester.widget<TextField>(find.byType(TextField));
    expect(search.controller!.text, selected.title);
    expect(cards, findsOneWidget);
    expect(tester.widget<ProjectCard>(cards).project.id, selected.id);
  });

  testWidgets('cancels, retries removal and reuses the add checklist', (
    tester,
  ) async {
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

    var project = makeProject(ProjectStatus.agregado);
    var removeCalls = 0;
    var previewCalls = 0;
    var addCalls = 0;
    final repository = FakeProjectRepository(
      () async => [ProjectGroup('group', 'Grupo', [project])],
      onRemoveProject: (id) async {
        expect(id, project.nodeId);
        removeCalls++;
        if (removeCalls == 1) throw ProjectFailureKind.unavailable;
        return project = makeProject(ProjectStatus.pendienteDeAgregar);
      },
      onPreviewAddProject: (id) async {
        expect(id, project.nodeId);
        expect(project.status, ProjectStatus.pendienteDeAgregar);
        previewCalls++;
        return (
          project: project,
          configItems: const [
            ConfigItem(ConfigItemKind.estado, 'Ejemplo de estado', true),
            ConfigItem(ConfigItemKind.campoEstimate, 'Estimate', false),
          ],
        );
      },
      onAddProject: (id) async {
        expect(id, project.nodeId);
        addCalls++;
        return project = makeProject(ProjectStatus.agregado);
      },
    );
    final controller = WorkspaceController(repository);
    addTearDown(controller.dispose);

    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectsWorkspaceScreen(
          controller: controller,
          footer: const SizedBox.shrink(),
          onProjects: () {},
          currentUserLogin: 'umbrella',
        ),
      ),
    );
    await tester.pumpAndSettle();

    final card = find.byType(ProjectCard);
    final remove = find.byWidgetPredicate(
      (widget) => widget is Tooltip && widget.message == 'Quitar',
    );
    final confirmation = find.text('Quitar de Umbrella');

    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.byType(RemoveProjectDialog), findsOneWidget);
    expect(find.textContaining('no se elimina ni se modifica'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(removeCalls, 0);
    expect(tester.widget<ProjectCard>(card).project.status, ProjectStatus.agregado);

    await tester.tap(remove);
    await tester.pumpAndSettle();
    await tester.tap(confirmation);
    await tester.pumpAndSettle();
    expect(find.byType(RemoveProjectDialog), findsOneWidget);
    expect(find.text('No pudimos quitar el proyecto. Vuelve a intentarlo.'), findsOneWidget);
    expect(controller.projectListing(ProjectStatus.agregado).items, hasLength(1));
    expect(controller.projectListing(ProjectStatus.pendienteDeAgregar).items, isEmpty);

    await tester.tap(confirmation);
    await tester.pumpAndSettle();
    expect(removeCalls, 2);
    expect(find.byType(RemoveProjectDialog), findsNothing);
    expect(card, findsOneWidget);
    expect(
      tester.widget<ProjectCard>(card).project.status,
      ProjectStatus.pendienteDeAgregar,
    );
    expect(controller.projectListing(ProjectStatus.agregado).items, isEmpty);

    final add = find.byWidgetPredicate(
      (widget) => widget is Tooltip && widget.message == 'Agregar a Umbrella',
    );
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(previewCalls, 1);
    expect(find.text('Ya presente'), findsOneWidget);
    expect(find.text('Se aplicará ahora'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Agregar a Umbrella'));
    await tester.pumpAndSettle();
    expect(addCalls, 1);
    expect(tester.widget<ProjectCard>(card).project.status, ProjectStatus.agregado);
    expect(controller.projectListing(ProjectStatus.pendienteDeAgregar).items, isEmpty);
  });
}
