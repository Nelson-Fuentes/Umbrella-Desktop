import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/home_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_tile.dart';
import 'package:umbrella_desktop/src/rust/api/core.dart';
import 'package:umbrella_desktop/src/rust/frb_generated.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('fake login opens a project through the core and returns home', (
    tester,
  ) async {
    const provider = String.fromEnvironment('UMBRELLA_PROVIDER_MODE');
    expect(provider, 'fake');
    final data = Directory.systemTemp.createTempSync('umbrella-us3-');
    addTearDown(() => data.deleteSync(recursive: true));
    await RustLib.init();
    await initCore(config: CoreConfigInput(
      githubClientId: '',
      dataDir: data.path,
      providerMode: provider,
      mockProjects: 'default',
    ));

    Future<void> waitUntil(bool Function() ready) async {
      for (var step = 0; step < 60 && !ready(); step++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> waitFor(Finder finder) async {
      await waitUntil(() => finder.evaluate().isNotEmpty);
      expect(finder, findsOneWidget);
    }

    await tester.pumpWidget(const ProviderScope(child: UmbrellaApp()));
    final login = find.text('Continuar con GitHub');
    await waitFor(login);
    await tester.tap(login);
    final authorize = find.text('Simular autorización');
    await waitFor(authorize);
    await tester.tap(authorize);
    final first = find.byWidgetPredicate(
      (widget) => widget is ProjectTile && widget.project.name == 'Login y gestión de sesión',
    );
    await waitFor(first);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    ).read(routerProvider);

    String currentPath() => router.routerDelegate.currentConfiguration.uri.path;

    Future<void> waitForHome() async {
      await waitUntil(() => currentPath() == '/');
      expect(currentPath(), '/');
      await waitFor(find.byType(HomeScreen));
      await waitFor(first);
    }

    final project = tester.widget<ProjectTile>(first).project;
    await tester.tap(first);
    await waitFor(find.text(project.description));
    expect(
      currentPath(),
      '/projects/${project.id}',
    );
    expect(find.textContaining('Última actividad:'), findsOneWidget);
    await tester.tap(find.text('Volver'));
    await waitForHome();
    router.go('/projects/missing');
    await waitFor(find.text('Proyecto no encontrado'));
    await tester.tap(find.text('Ir a Inicio'));
    await waitForHome();
  });
}
