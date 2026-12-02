import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_card.dart';
import 'package:umbrella_desktop/src/rust/api/core.dart';

import 'support/test_rust_library.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fake login lists projects and logout survives remount', (
    tester,
  ) async {
    const provider = String.fromEnvironment('UMBRELLA_PROVIDER_MODE');
    const projects = String.fromEnvironment(
      'UMBRELLA_MOCK_PROJECTS',
      defaultValue: 'default',
    );
    expect(provider, 'fake');
    final data = Directory.systemTemp.createTempSync('umbrella-us2-');
    addTearDown(() => data.deleteSync(recursive: true));
    await initTestRustLibrary();
    await initCore(
      config: CoreConfigInput(
        githubClientId: '',
        dataDir: data.path,
        providerMode: provider,
        mockProjects: projects,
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

    final workspace = find.byType(ProjectsWorkspaceScreen);
    final cards = find.descendant(
      of: workspace,
      matching: find.byType(ProjectCard),
    );
    await waitFor(workspace);

    if (projects == 'empty') {
      await waitFor(find.text('Crea un proyecto en GitHub para empezar.'));
      expect(find.text('Aún no tienes proyectos agregados'), findsOneWidget);
      expect(
        find.text('No tienes proyectos pendientes de agregar'),
        findsOneWidget,
      );
      expect(cards, findsNothing);
    } else {
      await waitFor(
        find.descendant(
          of: cards,
          matching: find.text('Login y gestión de sesión'),
        ),
      );
    }

    final logout = find.descendant(
      of: find.byType(UserMenu),
      matching: find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Cerrar sesión',
        description: 'botón Cerrar sesión',
      ),
    );
    await waitFor(logout);
    await tester.tap(logout);
    await waitFor(login);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const ProviderScope(child: UmbrellaApp()));
    await waitFor(login);
    expect(workspace, findsNothing);
  });
}
