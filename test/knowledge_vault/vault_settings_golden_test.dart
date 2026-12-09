@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/chat_controller.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/chat_screen.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_feed_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_rules_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/commit_dialog.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/feed_dialog.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_settings_page.dart';

import '../goldens/golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final board in ['config', 'feed', 'chat', 'commit']) {
    for (final dark in [false, true]) {
      final mode = dark ? 'oscuro' : 'claro';
      testWidgets('Vault US5 · $board · $mode', (tester) async {
        await _show(tester, board, _Vault(), dark: dark);
        if (board == 'config') {
          await tester.tap(find.text('Flujo de trabajo'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Seleccionar todas'));
          await tester.pumpAndSettle();
        }
        await expectLater(
          find.byKey(goldenWindowKey),
          matchesGoldenFile('goldens/feed_${board}_$mode.png'),
        );
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('Confirma el total y las notas revisadas antes de aprobar', (
    tester,
  ) async {
    final gateway = _Vault();
    await _show(tester, 'config', gateway);
    await tester.tap(find.text('Seleccionar todas'));
    await tester.pump();
    await tester.tap(find.text('Aprobar 2'));
    await tester.pumpAndSettle();
    expect(find.text('Aprobar 2 notas'), findsOneWidget);
    expect(find.textContaining('marcadas como revisadas'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(gateway.approved, isNull);
    await tester.tap(find.text('Aprobar 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();
    expect(gateway.approved?.$1, [
      '01-especificaciones/Flujo.md',
      '01-especificaciones/Regla.md',
    ]);
    expect(gateway.approved?.$2, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Agrupa notas y muestra el workflow en el pie', (tester) async {
    await _show(tester, 'config', _Vault());
    expect(
      find.text('Estados según REGLAS.md: borrador → aprobado'),
      findsOneWidget,
    );
    expect(find.text('Especificaciones'), findsOneWidget);
    expect(find.byType(Checkbox), findsNWidgets(2));
    expect(find.text('Sin estado'), findsNothing);
    await tester.tap(find.text('Todas · 4'));
    await tester.pumpAndSettle();
    expect(find.text('Raíz'), findsOneWidget);
    expect(find.text('Sin estado'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Cambiar y quitar el Vault se ofrecen en la cabecera', (
    tester,
  ) async {
    final actions = <bool>[];
    await _show(tester, 'config', _Vault(), onRemove: actions.add);
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar Vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar el Vault'));
    await tester.pumpAndSettle();
    expect(actions, [true, false]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('El refresco conserva búsqueda, selección y vista previa', (
    tester,
  ) async {
    final gateway = _Vault();
    await _show(tester, 'config', gateway);
    await tester.enterText(find.byType(TextField), 'Flujo.md');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flujo de trabajo'));
    await tester.pumpAndSettle();
    expect(gateway.opened, ('project', '01-especificaciones/Flujo.md'));
    expect(find.text('Vista previa', findRichText: true), findsOneWidget);
    expect(find.text('Aprobar 1'), findsNothing);
    await tester.tap(find.text('Seleccionar todas'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Flujo.md'), findsOneWidget);
    expect(find.text('Regla del Vault'), findsNothing);
    expect(find.text('Aprobar 1'), findsOneWidget);
    expect(gateway.reads, 1);
    gateway.revised = true;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(gateway.reads, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Aprueba sin diálogo, avanza y permite deshacer', (tester) async {
    final gateway = _Vault();
    await _show(tester, 'config', gateway);
    await tester.tap(find.text('Flujo de trabajo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar y ver siguiente'));
    await tester.pumpAndSettle();
    expect(gateway.approved?.$2, isFalse);
    expect(gateway.opened?.$2, '01-especificaciones/Regla.md');
    expect(find.text('Nota aprobada'), findsOneWidget);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('Nota restaurada'), findsOneWidget);
    expect(find.text('Flujo de trabajo'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('En ancho estrecho, Cambios permite volver a la lista', (
    tester,
  ) async {
    await _show(
      tester,
      'config',
      _Vault(),
      size: const Size(390, 650),
      changesOnly: true,
    );
    expect(find.text('Cambios del Vault'), findsOneWidget);
    await tester.tap(find.text('Flujo de trabajo'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Vista previa', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Volver a la lista'));
    await tester.pumpAndSettle();
    expect(find.text('Flujo de trabajo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('El puntero del submódulo requiere una decisión propia', (
    tester,
  ) async {
    final gateway = _Vault();
    await _show(tester, 'commit', gateway);
    await tester.tap(find.text('Commit y push'));
    await tester.pumpAndSettle();
    expect(gateway.pointer, isNull);
    await tester.tap(find.text('Solo el Vault'));
    await tester.pumpAndSettle();
    expect(gateway.pointer, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Cambios conserva ambos desplazamientos a 960 × 650', (
    tester,
  ) async {
    final gateway = _Vault()..extraNotes = 30;
    await _show(
      tester,
      'config',
      gateway,
      size: const Size(960, 650),
      changesOnly: true,
    );
    await tester.tap(find.text('Flujo de trabajo'));
    await tester.pumpAndSettle();
    final list = find.byKey(const PageStorageKey('vault-note-list'));
    final reader = find.byKey(
      const PageStorageKey('vault-preview-01-especificaciones/Flujo.md'),
    );
    double offset(Finder panel) => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: panel,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Scrollable &&
                      widget.axisDirection == AxisDirection.down,
                ),
              )
              .first,
        )
        .position
        .pixels;
    await tester.drag(list, const Offset(0, -250));
    await tester.drag(reader, const Offset(0, -250));
    await tester.pumpAndSettle();
    final offsets = (offset(list), offset(reader));
    expect(offsets.$1, greaterThan(0));
    expect(offsets.$2, greaterThan(0));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect((offset(list), offset(reader)), offsets);
    expect(gateway.reads, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _show(
  WidgetTester tester,
  String board,
  _Vault gateway, {
  bool dark = false,
  Size size = const Size(1440, 900),
  bool changesOnly = false,
  ValueChanged<bool>? onRemove,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final settings = VaultSettingsPage(
    projectId: 'project',
    gateway: gateway,
    onClose: () {},
    loadAgents: _agents,
    loadSessions: () async => [],
    onRules: () {},
    onRemove: onRemove,
    changesOnly: changesOnly,
  );
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: chatTheme(dark: dark),
      builder: (_, child) =>
          RepaintBoundary(key: goldenWindowKey, child: child),
      home: switch (board) {
        'chat' => ChatScreen(
          gateway: _Chat(),
          onConfiguration: () {},
          initialSession: 'feed-room',
          initialDraft:
              'Alimentación del Vault\n\nEmpieza por el área de configuración del proyecto.',
          buildSessionActions: (_, running) => VaultFeedChatActions(
            projectId: 'project',
            gateway: gateway,
            running: running,
            baseline: const {},
          ),
        ),
        'config' => settings,
        _ => Builder(
          builder: (context) => Stack(
            children: [
              settings,
              Positioned(
                bottom: 10,
                right: 10,
                child: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => board == 'feed'
                        ? FeedDialog(
                            projectId: 'project',
                            gateway: gateway,
                            loadAgents: _agents,
                          )
                        : CommitDialog(
                            projectId: 'project',
                            gateway: gateway,
                            isSubmodule: true,
                          ),
                  ),
                  child: const Text('Abrir diálogo'),
                ),
              ),
            ],
          ),
        ),
      },
    ),
  );
  await tester.pumpAndSettle();
  if (board == 'feed' || board == 'commit') {
    await tester.tap(find.text('Abrir diálogo'));
    await tester.pumpAndSettle();
  }
}

Future<List<FeedAgent>> _agents() async => [
  (
    id: 'codex',
    name: 'Codex',
    models: const ['gpt-5.4'],
    freeModelEntry: false,
    efforts: (_) => const {'low': 'Bajo', 'high': 'Alto'},
  ),
];

class _Vault implements VaultFeedGateway {
  (List<String>, bool)? approved;
  (String, String)? opened;
  bool? pointer;
  int reads = 0;
  bool revised = false;
  int extraNotes = 0;
  final _approvedPaths = <String>{};

  @override
  Future<String> readNote(String projectId, String path) async {
    opened = (projectId, path);
    reads++;
    return [
      '# Vista previa',
      '**Contenido de la nota**',
      for (var i = 0; i < extraNotes; i++) 'Párrafo $i',
    ].join('\n\n');
  }

  @override
  Future<VaultNoteListing> listNotes(String projectId) async => (
    workflow: const (
      field: 'revisión',
      pending: 'borrador',
      approved: 'aprobado',
      source: 'REGLAS.md',
    ),
    notes: [
      (
        path: '01_Index/index.md',
        title: 'Índice general',
        status: VaultNoteStatus.approved,
        reviewed: false,
        revision: '1',
      ),
      (
        path: 'sin-estado.md',
        title: 'Nota libre',
        status: null,
        reviewed: false,
        revision: '4',
      ),
      _draft('Flujo.md', 'Flujo de trabajo', reviewed: false),
      _draft('Regla.md', 'Regla del Vault', reviewed: true),
      for (var i = 0; i < extraNotes; i++)
        _draft('V-$i.md', 'Nota $i', reviewed: false),
    ],
  );

  VaultNote _draft(String file, String title, {required bool reviewed}) {
    final path = '01-especificaciones/$file';
    final isApproved = _approvedPaths.contains(path);
    return (
      path: path,
      title: title,
      status: isApproved ? VaultNoteStatus.approved : VaultNoteStatus.draft,
      reviewed: reviewed,
      revision: '$file/$isApproved/$revised',
    );
  }

  @override
  Future<VaultNoteResult> approveNotes(
    String projectId,
    List<String> paths, {
    required bool confirmReviewed,
  }) async {
    approved = (paths, confirmReviewed);
    _approvedPaths.addAll(paths);
    return (count: paths.length, skipped: <String>[]);
  }

  @override
  Future<VaultNoteResult> undoApproval(String projectId) async {
    final paths = approved?.$1 ?? [];
    _approvedPaths.removeAll(paths);
    return (count: paths.length, skipped: <String>[]);
  }

  @override
  Future<FeedPreview> prepareFeed(String projectId) async => (
    areas: const [
      (path: 'specs/002-project-config', count: 8),
      (path: 'specs/005-configure-knowledge-vault', count: 12),
    ],
    warnings: const <String>[],
    defaultRules: true,
    revision: 'preview',
  );

  @override
  Future<RulesChat> startFeed(
    String projectId,
    String agent,
    String? model,
    String? effort, {
    required String expected,
    required bool confirmed,
  }) async => (sessionId: 'feed-room', prompt: 'Alimentación del Vault');

  @override
  Future<bool> isSubmodule(String projectId) async => true;

  @override
  Future<void> commitVault(
    String projectId,
    String message, {
    required bool confirmPointer,
  }) async {
    pointer = confirmPointer;
  }
}

class _Chat implements ChatGateway {
  @override
  Future<ChatRoom> prepare() async => const ChatRoom(
    sessionId: 'feed-room',
    projectId: 'project',
    projectName: 'Umbrella-Specification',
    repositoryPath: '/proyectos/Umbrella-Specification',
    agentAvailable: true,
  );

  @override
  Stream<ChatEvent> send(String sessionId, String projectId, String text) =>
      const Stream.empty();

  @override
  Future<void> stop(String sessionId) async {}
}
