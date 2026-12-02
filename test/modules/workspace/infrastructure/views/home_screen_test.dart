import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/workspace_controller.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/availability.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/home_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_tile.dart';

import '../../../../helpers/fake_project_repository.dart';

void main() {
  testWidgets('filters the sidebar, displays disabled actions and logs out', (
    tester,
  ) async {
    var signedOut = false;
    var projects = [
      Project(
        'one',
        'Primer proyecto',
        '',
        DateTime.utc(2026),
        ProjectStatus.pendienteDeAgregar,
        owner: 'umbrella',
        number: 1,
        visibility: ProjectVisibility.publico,
        htmlUrl: 'https://github.com/umbrella/projects/1',
        availability: Availability.disponible,
      ),
      Project(
        'two',
        'Segundo proyecto',
        '',
        DateTime.utc(2025),
        ProjectStatus.agregado,
        owner: 'umbrella',
        number: 2,
        visibility: ProjectVisibility.publico,
        htmlUrl: 'https://github.com/umbrella/projects/2',
        availability: Availability.disponible,
      ),
    ];
    final controller = WorkspaceController(
      FakeProjectRepository(
        () async => [ProjectGroup('group', 'Grupo', projects)],
      ),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          controller: controller,
          displayName: 'Alex',
          footer: UserMenu(
            displayName: 'Alex',
            providerName: Future.value('Proveedor de prueba'),
            onLogout: () async {
              signedOut = true;
            },
          ),
          onProjects: () {},
          onProject: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hola, Alex'), findsOneWidget);
    expect(find.text('vía Proveedor de prueba'), findsOneWidget);
    expect(find.text('Segundo proyecto'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    final templates = tester.getSemantics(find.text('Explorar plantillas'));
    expect(
      templates,
      isSemantics(
        label: 'Explorar plantillas',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    expect(
      tester.widgetList<ProjectTile>(find.byType(ProjectTile))
          .every((tile) => !tile.selected),
      isTrue,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Grupo')),
      isSemantics(label: 'Grupo', isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await tester.tap(find.text('GRUPO'));
    await tester.pumpAndSettle();
    expect(find.text('Segundo proyecto'), findsNothing);
    await tester.tap(find.text('Buscar'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
      isTrue,
    );
    await tester.enterText(find.byType(TextField), 'PRIMER');
    await tester.pumpAndSettle();
    expect(find.text('Primer proyecto'), findsOneWidget);
    expect(find.text('Segundo proyecto'), findsNothing);
    await tester.enterText(find.byType(TextField), 'desconocido');
    await tester.pumpAndSettle();
    expect(find.text('Sin resultados'), findsOneWidget);
    projects = [];
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes proyectos'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(signedOut, isTrue);
  });
}
