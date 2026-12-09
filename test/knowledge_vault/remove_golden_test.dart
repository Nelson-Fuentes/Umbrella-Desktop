@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/remove_vault_dialog.dart';

import '../goldens/golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final submodule in [true, false]) {
    final mode = submodule ? 'submodulo' : 'mismo_repositorio';
    testWidgets('Quitar Vault en $mode', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      Future<void> unlink() async {
        calls++;
        if (calls == 1) throw StateError('No se pudo quitar el Vault.');
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: goldenWindowKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: chatTheme(dark: !submodule),
            home: Scaffold(
              appBar: AppBar(title: const Text('Configuración del Vault')),
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => RemoveVaultDialog(
                      vault: (
                        location: submodule
                            ? 'Umbrella-Vault'
                            : '.umbrella/.vault',
                        submodule: submodule,
                      ),
                      unlink: unlink,
                    ),
                  ),
                  child: const Text('Abrir confirmación'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir confirmación'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/remove_$mode.png'),
      );
      expect(calls, 0);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(find.byType(RemoveVaultDialog), findsNothing);

      await tester.tap(find.text('Abrir confirmación'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitar el Vault'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No se pudo quitar el Vault.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Quitar el Vault'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.byType(RemoveVaultDialog), findsNothing);
    });
  }
}
