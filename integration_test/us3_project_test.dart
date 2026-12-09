import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/project_config_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_card.dart';
import 'package:umbrella_desktop/src/rust/api/core.dart';

import 'support/test_rust_library.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'fake login previews a project through Core and returns to the list',
    (tester) async {
      const provider = String.fromEnvironment('UMBRELLA_PROVIDER_MODE');
      expect(provider, 'fake');
      final data = Directory.systemTemp.createTempSync('umbrella-us3-');
      addTearDown(() => data.deleteSync(recursive: true));
      await initTestRustLibrary();
      await initCore(
        config: CoreConfigInput(
          githubClientId: '',
          dataDir: data.path,
          providerMode: provider,
          mockProjects: 'default',
        ),
      );

      Future<void> waitFor(Finder finder) async {
        for (var step = 0; step < 60 && finder.evaluate().isEmpty; step++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsOneWidget);
      }

      await tester.pumpWidget(const ProviderScope(child: UmbrellaApp()));
      final login = find.text('Continuar con GitHub');
      await waitFor(login);
      await tester.tap(login);
      final authorize = find.text('Simular autorización');
      await waitFor(authorize);
      await tester.tap(authorize);

      const title = 'Login y gestión de sesión';
      final workspace = find.byType(ProjectsWorkspaceScreen);
      final project = find.byWidgetPredicate(
        (widget) => widget is ProjectCard && widget.project.title == title,
        description: 'tarjeta de $title',
      );
      await waitFor(project);
      final router = ProviderScope.containerOf(
        tester.element(workspace),
      ).read(routerProvider);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/projects');

      final add = find.descendant(
        of: project,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip && widget.message == 'Agregar a Umbrella',
          description: 'acción Agregar a Umbrella',
        ),
      );
      await waitFor(add);
      await tester.ensureVisible(add);
      await tester.pump();
      await tester.tap(add.hitTestable());

      final setup = find.byType(ProjectConfigScreen);
      await waitFor(find.text('Elige tu repositorio de especificaciones'));
      expect(tester.widget<ProjectConfigScreen>(setup).githubProjectNodeId, isNotNull);
      final cancel = find.descendant(
        of: setup,
        matching: find.byTooltip('Cancelar'),
      );
      await tester.tap(cancel);
      await tester.pumpAndSettle();

      expect(setup, findsNothing);
      expect(workspace, findsOneWidget);
      expect(project, findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/projects');
    },
  );
}
