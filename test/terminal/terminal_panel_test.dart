import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/terminal/infrastructure/views/terminal_panel.dart';

void main() {
  testWidgets('limpia la línea en shell POSIX antes de pegar y ejecutar', (
    tester,
  ) async {
    final transport = _FakeTerminalTransport();
    final commands = ValueNotifier<String?>(null);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TerminalPanel(
            commands: commands,
            onAttachOutput: (_) {},
            transport: transport,
          ),
        ),
      ),
    );
    await tester.pump();

    // Shell enables bracketed paste mode.
    transport.emitBytes(utf8.encode(r'$ \x1b[?2004h'));
    // Note: raw string above had literal \x1b; send actual ESC byte.
    transport.emitBytes([0x1b, ...utf8.encode('[?2004h')]);
    await tester.pump();

    commands.value = 'ls -la';
    await tester.pumpAndSettle();

    expect(transport.log, [
      'write:[5, 21]',
      'paste:ls -la:true:false',
      'write:[13]',
    ]);
  });

  testWidgets(
    'pide confirmación si no hay bracketed paste (posible programa en primer plano)',
    (tester) async {
      final transport = _FakeTerminalTransport();
      final commands = ValueNotifier<String?>(null);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalPanel(
              commands: commands,
              onAttachOutput: (_) {},
              transport: transport,
            ),
          ),
        ),
      );
      await tester.pump();

      transport.emitBytes(utf8.encode('Password: '));
      await tester.pump();

      commands.value = 'ls -la';
      await tester.pumpAndSettle();

      expect(find.text('Confirmar ejecución en terminal'), findsOneWidget);
      expect(transport.log, isEmpty);

      await tester.tap(find.byTooltip('Cancelar'));
      await tester.pumpAndSettle();
      expect(transport.log, isEmpty);

      commands.value = 'ls -la';
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ejecutar'));
      await tester.pumpAndSettle();

      expect(transport.log, ['paste:ls -la:false:true', 'write:[13]']);
    },
  );

  testWidgets(
    'espera a bracketed paste para comando multilínea pendiente sin error falso',
    (tester) async {
      final transport = _FakeTerminalTransport();
      final commands = ValueNotifier<String?>('echo uno\necho dos');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalPanel(
              commands: commands,
              onAttachOutput: (_) {},
              transport: transport,
              bracketedPasteTimeout: const Duration(milliseconds: 200),
            ),
          ),
        ),
      );
      await tester.pump();

      // First output packet arrives before bracketed paste is enabled.
      transport.emitBytes(utf8.encode('Welcome\r\n'));
      await tester.pump();
      expect(
        find.text('Esta terminal no admite pegado seguro de varias líneas.'),
        findsNothing,
      );

      // Second packet enables bracketed paste before timeout.
      transport.emitBytes([0x1b, ...utf8.encode('[?2004h\$ ')]);
      await tester.pumpAndSettle();

      expect(
        find.text('Esta terminal no admite pegado seguro de varias líneas.'),
        findsNothing,
      );
      expect(find.text('Ejecutar comando de varias líneas'), findsOneWidget);
      await tester.tap(find.byTooltip('Ejecutar'));
      await tester.pumpAndSettle();

      expect(transport.log, [
        'write:[5, 21]',
        'paste:echo uno\necho dos:true:true',
        'write:[13]',
      ]);
    },
  );

  testWidgets(
    'comando multilínea pendiente muestra error tras agotar el tiempo sin bracketed paste',
    (tester) async {
      final transport = _FakeTerminalTransport();
      final commands = ValueNotifier<String?>('echo uno\necho dos');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalPanel(
              commands: commands,
              onAttachOutput: (_) {},
              transport: transport,
              bracketedPasteTimeout: const Duration(milliseconds: 50),
            ),
          ),
        ),
      );
      await tester.pump();

      transport.emitBytes(utf8.encode(r'$ '));
      await tester.pump(const Duration(milliseconds: 80));

      expect(
        find.text('Esta terminal no admite pegado seguro de varias líneas.'),
        findsOneWidget,
      );
    },
  );
}

class _FakeTerminalTransport implements TerminalTransport {
  final _stream = StreamController<TerminalPacket>.broadcast();
  final log = <String>[];

  void emitBytes(List<int> bytes) {
    _stream.add(
      TerminalPacket('tab1', 'proj', true, Uint8List.fromList(bytes)),
    );
  }

  @override
  Stream<TerminalPacket> open() => _stream.stream;

  @override
  Future<void> write(TerminalPacket tab, Uint8List bytes) async {
    log.add('write:${bytes.toList()}');
  }

  @override
  Future<void> resize(TerminalPacket tab, int cols, int rows) async {}

  @override
  Future<void> close(TerminalPacket tab) async {}

  @override
  Future<void> paste(
    TerminalPacket tab,
    String text,
    bool bracketed,
    bool confirmedMultiline,
  ) async {
    log.add('paste:$text:$bracketed:$confirmedMultiline');
  }
}
