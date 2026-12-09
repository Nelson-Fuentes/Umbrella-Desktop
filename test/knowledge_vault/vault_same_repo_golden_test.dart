@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_controller.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/domain/vault_location.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_location_page.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_same_repo_page.dart';

import '../goldens/golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    testWidgets('Mismo repositorio en tema $theme', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = VaultController(_RecordingGateway(), 'project');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: chatTheme(dark: dark),
          home: RepaintBoundary(
            key: goldenWindowKey,
            child: VaultSameRepoPage(controller: controller, onLinked: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/vault_same_repo_$theme.png'),
      );
    });
  }

  for (final (option, expected) in [
    (null, '.umbrella/.vault'),
    ('./', '.'),
    ('Otra ruta…', 'docs/conocimiento'),
  ]) {
    testWidgets('Vincula $expected desde el selector de ubicación', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _RecordingGateway();
      final controller = VaultController(gateway, 'project');
      addTearDown(controller.dispose);
      var closed = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: chatTheme(dark: false),
          home: VaultLocationPage(
            controller: controller,
            onClose: () => closed = true,
          ),
        ),
      );
      await tester.tap(find.text('Usar el repositorio de especificaciones'));
      await tester.pumpAndSettle();
      if (option != null) {
        await tester.tap(find.text(option));
        await tester.pumpAndSettle();
      }
      if (option == 'Otra ruta…') {
        await tester.tap(find.byTooltip('Continuar'));
        await tester.pumpAndSettle();
        expect(find.text('Indica una carpeta.'), findsOneWidget);
        expect(gateway.linked, isNull);
        await tester.enterText(
          find.byType(TextFormField),
          ' docs/conocimiento ',
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Continuar'));
      await tester.pumpAndSettle();

      expect(gateway.linked, ('project', expected));
      expect(closed, isTrue);
      expect(find.byType(VaultSameRepoPage), findsNothing);
    });
  }
}

class _RecordingGateway implements VaultGateway {
  (String, String)? linked;

  @override
  Future<void> linkSameRepository(String projectId, String path) async {
    linked = (projectId, path);
  }

  @override
  Future<void> linkExistingRepository(
    String projectId,
    VaultLocation location,
  ) {
    throw StateError('US2 debe usar el repositorio activo.');
  }
}
