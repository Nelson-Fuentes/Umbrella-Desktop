@Tags(['golden'])
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_diagram.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_markdown.dart';

import 'golden_setup.dart';

const _source = '''
flowchart TD
  Root["Kadrix-Specification<br/>Raíz / Specs Repository<br/>GitHub: Nelson-Fuentes/Kadrix-Specification<br/>Visibilidad: privada<br/>Config: .umbrella/config.json, .gitmodules"]
  Vault["Kadrix-Vault<br/>Vault Repository<br/>GitHub: Nelson-Fuentes/Kadrix-Vault<br/>Submódulo: ./Kadrix-Vault"]
  Web["Kadrix-Web<br/>GitHub: Nelson-Fuentes/Kadrix-Web<br/>Submódulo: ./Kadrix-Web"]
  Native["Kadrix-Native<br/>GitHub: Nelson-Fuentes/Kadrix-Native<br/>Submódulo: ./Kadrix-Native"]
  Root -->|"submódulo"| Vault
  Root -->|"submódulo"| Web
  Root -->|"submódulo"| Native
''';

void main() {
  setUpAll(loadBrandFonts);
  for (final dark in [false, true]) {
    for (final width in [780.0, 400.0]) {
      final suffix =
          '${width == 400 ? 'estrecho' : 'normal'}_${dark ? 'oscuro' : 'claro'}';
      testWidgets('diagrama de repositorios $suffix', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 850);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final colors = dark ? ChatColors.dark : ChatColors.light;
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: chatTheme(dark: dark),
            home: RepaintBoundary(
              key: goldenWindowKey,
              child: Scaffold(
                body: SingleChildScrollView(
                  controller: scroll,
                  padding: ChatLayout.transcriptPadding,
                  child: Column(
                    children: [
                      ChatMarkdown(
                        text:
                            '### Arquitectura de repositorios\n\n```mermaid\n$_source```',
                        colors: colors,
                      ),
                      const SizedBox(height: 650),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final painter = find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter is RepositoryDiagramPainter,
        );
        expect(painter, findsOneWidget);
        await expectLater(
          find.byKey(goldenWindowKey),
          matchesGoldenFile('chat_mermaid_$suffix.png'),
        );
        await tester.tap(find.byTooltip('Acercar diagrama'));
        await tester.pumpAndSettle();
        final before = tester.getCenter(painter);
        final drag = await tester.startGesture(before);
        await drag.moveBy(const Offset(28, 0));
        await drag.moveBy(const Offset(32, 40));
        await drag.up();
        await tester.pumpAndSettle();
        expect(tester.getCenter(painter).dx, greaterThan(before.dx));
        expect(tester.getCenter(painter).dy, greaterThan(before.dy));
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: before,
            scrollDelta: const Offset(0, 130),
          ),
        );
        await tester.pumpAndSettle();
        expect(scroll.offset, greaterThan(0));
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Ajustar diagrama'));
        await tester.pumpAndSettle();
        expect(tester.getCenter(painter), before);
        await tester.tap(find.text('Ver código'));
        await tester.pumpAndSettle();
        expect(find.text(_source.trimRight()), findsOneWidget);
        await tester.tap(find.text('Ver diagrama'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Ver diagrama a pantalla completa'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Cerrar pantalla completa'), findsOneWidget);
        expect(find.textContaining('Ctrl + rueda'), findsOneWidget);

        String hint() => tester
            .widget<Text>(find.textContaining('Ctrl + rueda'))
            .data!;
        final fitted = hint();
        await tester.tap(find.byTooltip('Acercar diagrama').last);
        await tester.pump();
        expect(hint(), isNot(fitted));
        await tester.tap(find.byTooltip('Ajustar diagrama').last);
        await tester.pump();
        expect(hint(), fitted);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Cerrar pantalla completa'), findsNothing);
      });
    }
  }
}
