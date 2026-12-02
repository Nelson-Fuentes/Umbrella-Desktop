import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/src/rust/api/core.dart';
import 'package:umbrella_desktop/src/rust/frb_generated.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('fake login lists projects and logout returns to login', (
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
    await RustLib.init();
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
    await waitFor(
      find.text(
        projects == 'empty'
            ? 'Aún no tienes proyectos'
            : 'Login y gestión de sesión',
      ),
    );
    await waitFor(find.byTooltip('Cerrar sesión'));
    await tester.tap(find.byTooltip('Cerrar sesión'));
    await waitFor(login);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(const ProviderScope(child: UmbrellaApp()));
    await waitFor(login);
  });
}
