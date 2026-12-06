import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mermaid_flutter/mermaid_flutter.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_diagram.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_markdown.dart';

void main() {
  testWidgets('Markdown con tabla, cita, enlaces e imagen sin carga remota', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMarkdown(
            text:
                '# Título\n\n- **Elemento** con `código`\n\n> Una cita\n\n'
                '| Campo | Valor |\n| --- | --- |\n| Uno | Dos |\n\n'
                '[Sitio](https://example.com) ![Captura](https://example.com/image.png)',
            colors: ChatColors.light,
          ),
        ),
      ),
    );
    expect(find.text('Título'), findsOneWidget);
    expect(find.text('Una cita'), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Imagen: Captura'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Bloque de shell abierto y acción de terminal al completarse', (
    tester,
  ) async {
    String? command;
    Future<void> render(String text, ValueChanged<String>? terminal) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ChatMarkdown(
                text: text,
                colors: ChatColors.light,
                onTerminal: terminal,
              ),
            ),
          ),
        );
    await render('```bash\npwd', null);
    expect(find.text('pwd'), findsOneWidget);
    expect(find.byTooltip('Copiar'), findsOneWidget);
    expect(find.byTooltip('Ejecutar en terminal'), findsNothing);
    await render('```bash\npwd\n```', (value) => command = value);
    await tester.tap(find.byTooltip('Ejecutar en terminal'));
    expect(command, 'pwd');
    await render('```console\n\$ ls\narchivo\n```', (value) => command = value);
    await tester.tap(find.byTooltip('Ejecutar en terminal'));
    expect(command, 'ls');
    await render('```\nsalida\n```', (value) => command = value);
    expect(find.byTooltip('Ejecutar en terminal'), findsNothing);
  });

  testWidgets('Mermaid pinta un grafo y conserva el código incompatible', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMarkdown(
            text:
                '```mermaid\nflowchart TD\n Root["Raíz<br/>Especificaciones"] -->|"submódulo"| Vault["Vault"]\n```\n\n'
                '```mermaid\ntipoNoAdmitido\nA --> B\n```',
            colors: ChatColors.light,
          ),
        ),
      ),
    );
    expect(find.byType(ChatDiagram), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is ScenePainter,
      ),
      findsOneWidget,
    );
    expect(
      find.text('No se pudo dibujar este diagrama Mermaid.'),
      findsOneWidget,
    );
    expect(find.text('tipoNoAdmitido\nA --> B'), findsOneWidget);
  });

  const diagrams = {
    'graph': 'graph TD\n A --> B',
    'sequenceDiagram': 'sequenceDiagram\n Alice->>Bob: Hola',
    'classDiagram': 'classDiagram\n A <|-- B',
    'stateDiagram': 'stateDiagram\n [*] --> Inicio',
    'stateDiagram-v2': 'stateDiagram-v2\n [*] --> Inicio',
    'erDiagram': 'erDiagram\n EQUIPO ||--o{ PERSONA : incluye',
    'pie': 'pie\n "Uno" : 1\n "Dos" : 2',
    'gantt':
        'gantt\n dateFormat YYYY-MM-DD\n section Equipo\n Tarea :a1, 2026-01-01, 2d',
    'journey': 'journey\n title Trabajo\n section Preparar\n Una tarea: 5: Yo',
    'mindmap': 'mindmap\n Root\n  Hijo',
    'timeline': 'timeline\n title Historia\n 2026 : Inicio',
  };
  for (final entry in diagrams.entries) {
    testWidgets('Mermaid dibuja ${entry.key}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatMarkdown(
              text: '```mermaid\n${entry.value}\n```',
              colors: ChatColors.light,
            ),
          ),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter is ScenePainter,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('bash con prefijo \$ quita el prompt al ejecutar en terminal', (
    tester,
  ) async {
    String? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMarkdown(
            text: '```bash\n\$ ls -la\n\$ pwd\n```',
            colors: ChatColors.light,
            onTerminal: (command) => sent = command,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Ejecutar en terminal'));
    await tester.pump();
    expect(sent, 'ls -la\npwd');
  });
}
