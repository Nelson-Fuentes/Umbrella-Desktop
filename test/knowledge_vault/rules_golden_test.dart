@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_rules_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/rules_editor.dart';

import '../goldens/golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    testWidgets('Reglas del Vault en tema $theme', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(_Gateway(), dark: dark));
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/rules_$theme.png'),
      );
    });
  }

  testWidgets(
    'Confirma cambios revisados y conserva el borrador al abrir el chat',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _Gateway(reviewed: true);
      RulesChat? opened;
      await tester.pumpWidget(
        _app(gateway, onOpenChat: (chat) => opened = chat),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '# Propuesta');
      await tester.pump();
      await tester.tap(find.byTooltip('Guardar reglas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(gateway.saved, isNull);

      await tester.tap(find.text('Predeterminado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('sonnet').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Definir con un agente'));
      await tester.tap(find.text('Definir con un agente'));
      await tester.pumpAndSettle();
      expect(gateway.request, ('claude_code', 'sonnet', '# Propuesta'));
      expect(opened?.sessionId, 'rules-session');
      expect(gateway.saved, isNull);

      await tester.tap(find.byTooltip('Guardar reglas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aprobar y guardar'));
      await tester.pumpAndSettle();
      expect(gateway.saved, ('# Propuesta', true));
    },
  );
}

Widget _app(
  _Gateway gateway, {
  bool dark = false,
  ValueChanged<RulesChat>? onOpenChat,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: chatTheme(dark: dark),
  home: RepaintBoundary(
    key: goldenWindowKey,
    child: RulesEditor(
      projectId: 'project',
      gateway: gateway,
      loadAgents: () async => const [
        (
          id: 'claude_code',
          name: 'Claude Code',
          models: ['sonnet'],
          freeModelEntry: false,
        ),
      ],
      onOpenChat: onOpenChat ?? (_) {},
      onClose: () {},
    ),
  ),
);

class _Gateway implements VaultRulesGateway {
  _Gateway({this.reviewed = false});

  final bool reviewed;
  (String, bool)? saved;
  (String, String?, String)? request;

  @override
  Future<VaultRules?> readRules(String projectId) async => (
    content:
        '# Reglas del Vault · SDD Umbrella\n\n'
        '- Consulta primero el índice del Vault.\n'
        '- Documenta una idea por nota y usa wikilinks.\n'
        '- Deja las notas nuevas en draft hasta su aprobación.\n',
    path: 'REGLAS.md',
    isDefault: !reviewed,
    reviewed: reviewed,
    draft: false,
  );

  @override
  Future<VaultRules> saveRules(
    String projectId,
    VaultRules expected,
    String content, {
    required bool confirmReviewed,
  }) async {
    saved = (content, confirmReviewed);
    return (
      content: content,
      path: expected.path,
      isDefault: false,
      reviewed: reviewed,
      draft: false,
    );
  }

  @override
  Future<RulesChat> startRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  ) async {
    request = (agent, model, proposal);
    return (sessionId: 'rules-session', prompt: proposal);
  }
}
