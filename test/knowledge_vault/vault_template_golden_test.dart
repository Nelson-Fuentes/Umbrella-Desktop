@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_template_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/domain/vault_failure.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_template_page.dart';

import '../goldens/golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    for (final unavailable in [false, true]) {
      final board = unavailable ? 'error' : 'selection';
      testWidgets('Plantilla $board en tema $theme', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 900);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final gateway = _Gateway();
        var created = false;
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: chatTheme(dark: dark),
            home: RepaintBoundary(
              key: goldenWindowKey,
              child: VaultTemplatePage(
                gateway: gateway,
                projectId: 'project',
                path: '.umbrella/.vault',
                onCreated: () => created = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (unavailable) {
          await tester.tap(find.byTooltip('Crear el Vault'));
          await tester.pumpAndSettle();
          expect(gateway.requests, [true]);
          expect(created, isFalse);
        }
        await expectLater(
          find.byKey(goldenWindowKey),
          matchesGoldenFile('goldens/vault_template_${board}_$theme.png'),
        );
        if (unavailable) {
          await tester.tap(find.byTooltip('Reintentar'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Continuar sin plantilla'));
          await tester.pumpAndSettle();
          expect(gateway.requests, [true, true, false]);
          expect(created, isTrue);
        }
      });
    }
  }
}

class _Gateway implements VaultTemplateGateway {
  final requests = <bool>[];

  @override
  Future<void> createVault(
    String projectId,
    String path, {
    required bool useTemplate,
  }) async {
    expect(projectId, 'project');
    expect(path, '.umbrella/.vault');
    requests.add(useTemplate);
    if (useTemplate) {
      throw const VaultFailure('template_unavailable', 'Sin conexión.');
    }
  }

  @override
  Future<void> createVaultInRepository(
    String projectId,
    String repositoryUrl,
    String path, {
    required bool useTemplate,
  }) => createVault(projectId, path, useTemplate: useTemplate);
}
