@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_controller.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/domain/vault_location.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_location_page.dart';

import '../goldens/golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    testWidgets('Elegir dónde vive el Vault en tema $theme', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = VaultController(_UnusedGateway(), 'project');
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: chatTheme(dark: dark),
          home: RepaintBoundary(
            key: goldenWindowKey,
            child: VaultLocationPage(controller: controller, onClose: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/vault_location_$theme.png'),
      );
    });
  }
}

class _UnusedGateway implements VaultGateway {
  @override
  Future<void> linkSameRepository(String projectId, String path) {
    throw StateError('El golden no debe vincular el Vault.');
  }

  @override
  Future<void> linkExistingRepository(
    String projectId,
    VaultLocation location,
  ) {
    throw StateError('El golden no debe ejecutar operaciones de Git.');
  }
}
