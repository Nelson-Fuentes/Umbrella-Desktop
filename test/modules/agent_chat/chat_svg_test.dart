import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_markdown.dart';

const _svg = '''```svg
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="1080" viewBox="0 0 1200 1080" font-family="Segoe UI, Arial, sans-serif">
  <defs>
    <marker id="arr" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="#37474f"/></marker>
    <filter id="sh" x="-5%" y="-5%" width="110%" height="115%"><feDropShadow dx="0" dy="2" stdDeviation="2" flood-color="#000" flood-opacity="0.12"/></filter>
  </defs>
  <text x="600" y="36" text-anchor="middle" font-size="26" font-weight="700" fill="#263238">BrewDex · Arquitectura</text>
  <g filter="url(#sh)"><rect x="470" y="72" width="260" height="56" rx="28" fill="#fff" stroke="#546e7a" stroke-width="2"/>
  <text x="600" y="106" text-anchor="middle" font-size="18" font-weight="600" fill="#263238">🧑 Usuario · navegador</text></g>
  <line x1="600" y1="128" x2="600" y2="150" stroke="#37474f" stroke-width="2" marker-end="url(#arr)"/>
</svg>
```''';

void main() {
  testWidgets('renderiza un bloque svg sin errores', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChatMarkdown(text: _svg, colors: ChatColors.light),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
