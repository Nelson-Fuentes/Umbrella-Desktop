@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/agent_rules_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/rules_merge_dialog.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/symlink_fallback_dialog.dart';

import '../goldens/golden_setup.dart';

const _merge = (
  snapshot: '{}',
  agents: '## Edición\nUsa las herramientas de edición del agente.',
  claude: '## Submódulos\nMantén la referencia a la rama main.',
  defaults: '## Base de conocimiento\nConsulta el índice y sigue sus enlaces.',
  proposed:
      '<!-- umbrella:approved-agent-rules -->\n'
      '## Edición\nUsa las herramientas de edición del agente.\n\n'
      '## Submódulos\nMantén la referencia a la rama main.\n\n'
      '## Base de conocimiento\nConsulta el índice y sigue sus enlaces.',
  primary: 'AGENTS.md',
  secondary: 'CLAUDE.md',
  diverged: true,
);

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    testWidgets('Merge y NoLink en tema $theme', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final writes = <(String, bool)>[];
      await tester.pumpWidget(
        RepaintBoundary(
          key: goldenWindowKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: chatTheme(dark: dark),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<RulesLinkOutcome>(
                    context: context,
                    builder: (_) => RulesMergeDialog(
                      load: () async => _merge,
                      save: (expected, content, synchronized) async {
                        expect(expected, _merge);
                        writes.add((content, synchronized));
                        return synchronized
                            ? RulesLinkOutcome.synchronized
                            : RulesLinkOutcome.symlinkUnsupported;
                      },
                      agentHelp: (_) => const SizedBox.shrink(),
                    ),
                  ),
                  child: const Text('Reglas de los agentes'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Reglas de los agentes'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/rules_merge_$theme.png'),
      );
      expect(writes, isEmpty);

      final edited = '${_merge.proposed}\n\nRegla adicional.';
      await tester.enterText(find.byType(TextField), edited);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.tap(find.text('Aprobar y vincular'));
      await tester.pumpAndSettle();
      expect(find.byType(SymlinkFallbackDialog), findsOneWidget);
      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/symlink_fallback_$theme.png'),
      );
      expect(writes, [(edited, false)]);

      await tester.tap(
        find.descendant(
          of: find.byType(SymlinkFallbackDialog),
          matching: find.text('Cancelar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(writes, [(edited, false)]);
      await tester.tap(find.text('Aprobar y vincular'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mantener sincronizados'));
      await tester.pumpAndSettle();
      expect(writes, [(edited, false), (edited, false), (edited, true)]);
      expect(find.byType(RulesMergeDialog), findsNothing);
    });
  }
}
