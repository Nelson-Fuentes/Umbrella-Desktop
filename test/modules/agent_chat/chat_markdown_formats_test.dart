import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_diagram.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_external_diagram.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_markdown.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_svg.dart';

Future<void> _show(
  WidgetTester tester,
  String text, {
  ChatDiagramExecutor? executor,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ChatMarkdown(
            text: text,
            colors: ChatColors.light,
            diagramExecutor: executor,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renderiza LaTeX en línea y en bloque', (tester) async {
    await _show(tester, r'''
Las fórmulas $x^2$, $\alpha$ y $a_i$ aparecen en línea.

$$
x + y = 3
$$

$$z=2$$

```tex
\frac{1}{2}
```
''');
    final formulas = tester.widgetList<Math>(find.byType(Math));
    expect(formulas.map((math) => math.mathStyle), [
      MathStyle.text,
      MathStyle.text,
      MathStyle.text,
      MathStyle.display,
      MathStyle.display,
      MathStyle.display,
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('conserva monedas, saltos de línea y LaTeX inválido', (
    tester,
  ) async {
    await _show(tester, r'''
cuesta $5 y $6

$HOME/$USER

A=$X;B=$Y

$x
+y$

Error: $\notarealcommand$
''');
    expect(find.text(r'cuesta $5 y $6'), findsOneWidget);
    expect(find.text(r'$HOME/$USER'), findsOneWidget);
    expect(find.text(r'A=$X;B=$Y'), findsOneWidget);
    expect(find.byType(Math), findsOneWidget);
    expect(find.text(r'$\notarealcommand$'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('JSON conserva todo el código en texto seleccionable', (
    tester,
  ) async {
    const json = '{"tag": "<a>&", "number": 42, "ok": true}';
    await _show(tester, '```json\n$json\n```');
    final code = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(code.textSpan?.toPlainText(), json);
    expect(find.byTooltip('Copiar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('colorea las líneas de diff y conserva sus saltos', (
    tester,
  ) async {
    const source = '-antes\n+después\n contexto';
    await _show(tester, '```diff\n$source\n```');
    final span = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .textSpan!;
    expect(span.toPlainText(), source);
    final removed = span.children![0] as TextSpan;
    final added = span.children![1] as TextSpan;
    expect(removed.style!.color, BrandColors.danger);
    expect(added.style!.color, isNot(removed.style!.color));
  });

  testWidgets('un lenguaje desconocido conserva el texto plano', (
    tester,
  ) async {
    await _show(tester, '```lenguaje-inexistente\n<&> texto\n```');
    final code = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(code.data, '<&> texto');
  });

  testWidgets('traduce DOT y PlantUML cuando faltan los binarios', (
    tester,
  ) async {
    final tools = <ChatDiagramTool>[];
    await _show(
      tester,
      '''
```dot
digraph { rankdir="LR"; a [label="[Inicio]"]; a -> b [label="siguiente"]; }
```

```puml
@startuml
actor Usuario
participant API as Backend
Usuario -> Backend : Hola
@enduml
```
''',
      executor: (tool, _) async {
        tools.add(tool);
        return null;
      },
    );
    final diagrams = tester.widgetList<ChatDiagram>(find.byType(ChatDiagram));
    expect(tools, [ChatDiagramTool.graphviz, ChatDiagramTool.plantuml]);
    expect(diagrams.first.source, contains('flowchart LR'));
    expect(diagrams.first.source, contains('-->|siguiente|'));
    expect(diagrams.last.source, contains('actor p0 as Usuario'));
    expect(diagrams.last.source, contains('participant p1 as API'));
    expect(diagrams.last.source, contains('p0->>p1: Hola'));
    expect(
      find.byTooltip('Ver diagrama a pantalla completa'),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('espera al cierre, conserva la fuente y reutiliza el SVG', (
    tester,
  ) async {
    var calls = 0;
    Future<String?> render(ChatDiagramTool tool, String source) async {
      calls++;
      return '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20">'
          '<rect width="20" height="20"/></svg>';
    }

    const source = 'graph { a -- b }';
    const open = '````graphviz\n$source';
    await _show(tester, open, executor: render);
    await _show(tester, '$open\n```', executor: render);
    expect(calls, 0);

    const closed = '$open\n````';
    await _show(tester, closed, executor: render);
    final svg = tester.widget<ChatSvg>(find.byType(ChatSvg));
    expect(svg.label, 'graphviz');
    expect(svg.code, source);
    final messenger = tester.binding.defaultBinaryMessenger;
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.tap(find.byTooltip('Copiar'));
    expect(copied, source);
    await tester.tap(find.byTooltip('Ver código'));
    await tester.pumpAndSettle();
    expect(find.text(source), findsOneWidget);
    await _show(tester, 'Antes\n\n$closed', executor: render);
    expect(calls, 1);
  });

  testWidgets('muestra el original si no hay traducción disponible', (
    tester,
  ) async {
    await _show(
      tester,
      '```plantuml\nclass Order\n```',
      executor: (_, _) async => null,
    );
    expect(
      find.text('Instala PlantUML para ver este diagrama'),
      findsOneWidget,
    );
    expect(find.text('class Order'), findsOneWidget);
  });

  testWidgets('solo renderiza diagramas con la valla correcta cerrada', (
    tester,
  ) async {
    final rendered = <String>[];
    Future<String?> render(ChatDiagramTool tool, String source) async {
      rendered.add(source);
      return null;
    }

    const tilde = '~~~dot\ngraph { a -- b }';
    await _show(tester, '$tilde\n```', executor: render);
    const backticks = '````dot\ngraph {\n```\na -- b\n}';
    await _show(tester, backticks, executor: render);
    expect(rendered, isEmpty);

    await _show(tester, '$tilde\n~~~', executor: render);
    await _show(tester, '$backticks\n````', executor: render);
    expect(rendered, ['graph { a -- b }', 'graph {\n```\na -- b\n}']);
  });

  testWidgets('distingue un diagrama grande y reintenta un render ausente', (
    tester,
  ) async {
    var calls = 0;
    Future<String?> render(ChatDiagramTool tool, String source) async {
      calls++;
      return calls == 1 ? null : '<svg width="20" height="20"></svg>';
    }

    final large = 'x' * 20001;
    await _show(tester, '```dot\n$large\n```', executor: render);
    expect(
      find.text('El diagrama es demasiado grande para dibujarlo'),
      findsOneWidget,
    );
    expect(calls, 0);

    const diagram = '```plantuml\nclass Retry\n```';
    await _show(tester, diagram, executor: render);
    expect(
      find.text('Instala PlantUML para ver este diagrama'),
      findsOneWidget,
    );
    await _show(tester, 'Sin diagrama', executor: render);
    await _show(tester, diagram, executor: render);
    expect(calls, 2);
    expect(find.byType(ChatSvg), findsOneWidget);
  });

  testWidgets('conserva el código de PlantUML con errores o varios bloques', (
    tester,
  ) async {
    var calls = 0;
    Future<String?> render(ChatDiagramTool tool, String source) async {
      calls++;
      return '<svg data-diagram-type="ERROR"></svg>';
    }

    await _show(tester, '```plantuml\nclass Broken\n```', executor: render);
    expect(find.text('class Broken'), findsOneWidget);
    expect(find.byType(ChatSvg), findsNothing);
    expect(find.text('Instala PlantUML para ver este diagrama'), findsNothing);

    const multiple = '@startuml\nclass A\n@enduml\n@startuml\nclass B\n@enduml';
    await _show(tester, '```plantuml\n$multiple\n```', executor: render);
    expect(find.text(multiple), findsOneWidget);
    expect(calls, 1);
  });
}
