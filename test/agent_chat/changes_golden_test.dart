@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/changes_controller.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/changes_tab.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/diff_viewer.dart';
import 'package:umbrella_desktop/shared/widgets/markdown/markdown_preview.dart';
import 'package:umbrella_desktop/shared/session_note_approval.dart';

import '../goldens/golden_setup.dart';

const _note = 'Vault/02_Notas/chat/sesiones.md';
const _files = <ChangeData>[
  {
    'path': _note,
    'state': 'modified',
    'added': 2,
    'removed': 1,
    'markdown': true,
  },
  {
    'path': 'Vault/02_Notas/configuracion/proyecto.md',
    'state': 'new',
    'added': 9,
    'removed': 0,
    'markdown': true,
  },
  {
    'path': 'Vault/00_Schema/propuesta.md',
    'state': 'deleted',
    'added': 0,
    'removed': 4,
    'markdown': true,
  },
];

const _old = {
  'text': 'Cada turno guarda su historial.',
  'kind': 'removed',
  'old_line': 3,
};
const _new = {
  'text': 'Cada sesión guarda su historial.',
  'kind': 'added',
  'new_line': 3,
};
const _more = {
  'text': 'Puedes revisar los cambios antes de aprobar.',
  'kind': 'added',
  'new_line': 4,
};
const _heading = {
  'text': '# Sesiones del chat',
  'kind': 'context',
  'old_line': 1,
  'new_line': 1,
};
const _blank = {'text': '', 'kind': 'context', 'old_line': 2, 'new_line': 2};
const _preview = '''
# Sesiones del chat

Cada sesión guarda su historial. Puedes revisar los cambios antes de aprobar.

## Flujo

```mermaid
flowchart LR
  U[Usuario] --> C[Chat] --> V[Nota draft]
```

## Estados

| Estado | Acción |
| --- | --- |
| draft | Revisar |
| approved | Guardar |

- [x] Nota enlazada
- [ ] Revisión humana
''';

class _Gateway implements SessionChangesGateway, SessionNoteApproval {
  const _Gateway();

  @override
  Future<List<ChangeData>> changes(String session) async => _files;

  @override
  Future<ChangeData> diff(
    String session,
    String path,
    bool split,
    int chunk,
  ) async => split
      ? {
          'split': [
            [_heading, _heading],
            [_blank, _blank],
            [_old, _new],
            [null, _more],
          ],
        }
      : {
          'inline': [_heading, _blank, _old, _new, _more],
        };

  @override
  Future<ChangeData> preview(String session, String path, int chunk) async => {
    'markdown': true,
    'text': _preview,
  };

  @override
  Future<List<SessionDraft>> drafts(String project, List<String> paths) async =>
      [
        for (final path in paths)
          (path: path, id: path, reviewed: false, pending: 'borrador'),
      ];

  @override
  Future<int> approve(
    String project,
    List<String> ids, {
    required bool confirmReviewed,
  }) async => ids.length;
}

class _Approval implements SessionNoteApproval {
  final approved = <String>[];
  bool? confirmedReview;

  @override
  Future<List<SessionDraft>> drafts(String project, List<String> paths) async =>
      [
        for (final path in paths.where((path) => !approved.contains(path)))
          (path: path, id: path, reviewed: path == _note, pending: 'borrador'),
      ];

  @override
  Future<int> approve(
    String project,
    List<String> ids, {
    required bool confirmReviewed,
  }) async {
    approved.addAll(ids);
    confirmedReview = confirmReviewed;
    return ids.length;
  }
}

void main() {
  setUpAll(loadBrandFonts);
  const gateway = _Gateway();

  Future<void> render(
    WidgetTester tester,
    Widget page,
    Size size,
    bool dark,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: chatTheme(dark: dark),
        home: RepaintBoundary(
          key: goldenWindowKey,
          child: Scaffold(body: page),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  for (final dark in [false, true]) {
    final suffix = dark ? 'oscuro' : 'claro';
    final fileSuffix = dark ? '_oscuro' : '';
    final colors = dark ? ChatColors.dark : ChatColors.light;
    testWidgets('Changes $suffix', (tester) async {
      final controller = ChangesController(gateway, gateway);
      addTearDown(controller.dispose);
      controller.scope('project', 'session');
      await render(
        tester,
        ChangesTab(controller: controller, colors: colors, session: 'session'),
        const Size(355, 525),
        dark,
      );
      controller.select(_note, true);
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('goldens/session_changes$fileSuffix.png'),
      );
    });

    for (final (mode, name) in const [
      (DiffMode.inline, 'inline'),
      (DiffMode.split, 'split'),
      (DiffMode.preview, 'preview'),
    ]) {
      testWidgets('Diff $name $suffix', (tester) async {
        await render(
          tester,
          DiffViewer(
            change: SessionFileChange(_files.first),
            colors: colors,
            initialMode: mode,
            onBack: () {},
            approve: () {},
            pendingStatus: 'borrador',
            load: (mode, chunk) => switch (mode) {
              DiffMode.inline || DiffMode.split => gateway.diff(
                'session',
                _note,
                mode == DiffMode.split,
                chunk,
              ),
              _ => gateway.preview('session', _note, chunk),
            },
          ),
          Size(820, mode == DiffMode.preview ? 625 : 520),
          dark,
        );
        await expectLater(
          find.byKey(goldenWindowKey),
          matchesGoldenFile('goldens/session_diff_$name$fileSuffix.png'),
        );
        if (mode == DiffMode.preview) {
          expect(find.byTooltip('Ver código'), findsOneWidget);
          expect(
            find.textContaining('Nota enlazada', findRichText: true),
            findsOneWidget,
          );
        }
        await tester.tap(find.byTooltip('Abrir el archivo completo'));
        await tester.pumpAndSettle();
        expect(find.text(_preview), findsOneWidget);
      });
    }
  }

  testWidgets(
    'La selección masiva confirma notas revisadas y actualiza la lista',
    (tester) async {
      final approval = _Approval();
      final controller = ChangesController(gateway, approval);
      addTearDown(controller.dispose);
      controller.scope('project', 'session');
      await render(
        tester,
        ChangesTab(
          controller: controller,
          colors: ChatColors.light,
          session: 'session',
        ),
        const Size(355, 525),
        false,
      );
      await tester.tap(find.text('sesiones.md'));
      await tester.pumpAndSettle();
      expect(find.text('borrador'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Aprobar'), findsOneWidget);
      await tester.tap(find.byTooltip('Volver a la lista'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aprobar todas las pendientes (2)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('incluye notas revisadas'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Aprobar'));
      await tester.pumpAndSettle();
      expect(approval.approved, [_files[0]['path'], _files[1]['path']]);
      expect(approval.confirmedReview, isTrue);
      expect(find.text('2 de 2 notas aprobadas'), findsOneWidget);
      expect(find.text('Aprobar seleccionadas'), findsNothing);
    },
  );

  testWidgets('Conserva la línea al cambiar de modo', (tester) async {
    final lines = [
      for (var number = 1; number <= 100; number++)
        {
          'text': 'Línea $number',
          'kind': 'context',
          'old_line': number,
          'new_line': number,
        },
    ];
    await render(
      tester,
      DiffViewer(
        change: SessionFileChange(_files.first),
        colors: ChatColors.light,
        load: (mode, _) async => switch (mode) {
          DiffMode.inline => {'inline': lines},
          DiffMode.split => {
            'split': [
              for (final line in lines) [line, line],
            ],
          },
          _ => {'markdown': true, 'text': '# Sesiones'},
        },
      ),
      const Size(820, 520),
      false,
    );
    ListView list() => tester.widget<ListView>(find.byType(ListView));
    const extent = 22.0;
    list().controller!.jumpTo(extent * 35);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dos versiones'));
    await tester.pumpAndSettle();
    expect(list().controller!.offset, extent * 36);
    await tester.tap(find.text('Vista previa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modificaciones'));
    await tester.pumpAndSettle();
    expect(list().controller!.offset, extent * 35);
  });

  testWidgets('Las líneas largas saltan en lugar de cortarse', (tester) async {
    final long = {'text': 'palabra ' * 60, 'kind': 'added', 'new_line': 1};
    final short = {'text': 'corta', 'kind': 'added', 'new_line': 2};
    await render(
      tester,
      DiffViewer(
        change: SessionFileChange(_files.first),
        colors: ChatColors.light,
        load: (_, _) async => {
          'inline': [long, short],
        },
      ),
      const Size(420, 520),
      false,
    );
    final wrapped = tester.getSize(find.text(long['text']! as String));
    final plain = tester.getSize(find.text('corta'));
    expect(wrapped.width, lessThan(420));
    expect(wrapped.height, greaterThan(plain.height * 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Vista previa dibuja secuencia y estados y conserva Mermaid no admitido',
    (tester) async {
      await render(
        tester,
        SingleChildScrollView(
          child: MarkdownPreview(
            text: '''
```mermaid
sequenceDiagram
  Usuario->>Chat: Revisar cambios
```

```mermaid
stateDiagram-v2
  Draft --> Approved
```

```mermaid
pie
  "Páginas" : 3
```

El documento sigue.
''',
            colors: ChatColors.light,
            path: _note,
          ),
        ),
        const Size(820, 850),
        false,
      );
      expect(find.byTooltip('Ver código'), findsNWidgets(2));
      expect(find.text('Tipo de diagrama no admitido.'), findsOneWidget);
      expect(
        find.textContaining('Páginas', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('El documento sigue.', findRichText: true),
        findsOneWidget,
      );
    },
  );
}
