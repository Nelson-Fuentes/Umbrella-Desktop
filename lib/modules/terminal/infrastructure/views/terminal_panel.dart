import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../../src/rust/api/terminal.dart' as native;

class TerminalPacket {
  const TerminalPacket(this.id, this.projectId, this.running, this.bytes);
  final String id;
  final String projectId;
  final bool running;
  final Uint8List bytes;
}

abstract interface class TerminalTransport {
  Stream<TerminalPacket> open();
  Future<void> write(TerminalPacket tab, Uint8List bytes);
  Future<void> resize(TerminalPacket tab, int cols, int rows);
  Future<void> close(TerminalPacket tab);
  Future<void> paste(
    TerminalPacket tab,
    String text,
    bool bracketed,
    bool confirmedMultiline,
  );
}

class NativeTerminalTransport implements TerminalTransport {
  const NativeTerminalTransport();
  @override
  Stream<TerminalPacket> open() => native
      .openTerminal(cols: 80, rows: 24)
      .map(
        (event) => TerminalPacket(
          event.id,
          event.projectId,
          event.running,
          event.bytes,
        ),
      );
  @override
  Future<void> write(TerminalPacket tab, Uint8List bytes) =>
      native.writeTerminal(projectId: tab.projectId, id: tab.id, bytes: bytes);
  @override
  Future<void> resize(TerminalPacket tab, int cols, int rows) =>
      native.resizeTerminal(
        projectId: tab.projectId,
        id: tab.id,
        cols: cols,
        rows: rows,
      );
  @override
  Future<void> close(TerminalPacket tab) =>
      native.closeTerminal(projectId: tab.projectId, id: tab.id);
  @override
  Future<void> paste(
    TerminalPacket tab,
    String text,
    bool bracketed,
    bool confirmedMultiline,
  ) => native.pasteTerminalCommand(
    projectId: tab.projectId,
    id: tab.id,
    text: text,
    bracketed: bracketed,
    confirmedMultiline: confirmedMultiline,
  );
}

class TerminalPanel extends StatefulWidget {
  const TerminalPanel({
    super.key,
    required this.commands,
    required this.onAttachOutput,
    this.transport = const NativeTerminalTransport(),
    this.bracketedPasteTimeout = const Duration(milliseconds: 1500),
  });

  final ValueNotifier<String?> commands;
  final ValueChanged<String> onAttachOutput;
  final TerminalTransport transport;
  final Duration bracketedPasteTimeout;

  @override
  State<TerminalPanel> createState() => _TerminalPanelState();
}

class _Tab {
  _Tab(this.title);
  final String title;
  final Terminal terminal = Terminal(maxLines: 2000);
  final FocusNode focus = FocusNode();
  TerminalPacket? packet;
  StreamSubscription<TerminalPacket>? subscription;
  ByteConversionSink? decoder;
}

class _TerminalPanelState extends State<TerminalPanel> {
  final _tabs = <_Tab>[];
  _Tab? _active;
  String? _error;
  String? _pendingCommand;
  Timer? _pendingTimer;
  int _next = 1;

  @override
  void initState() {
    super.initState();
    widget.commands.addListener(_handleCommand);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _newTab();
      _handleCommand();
    });
  }

  void _newTab() {
    final tab = _Tab('Terminal ${_next++}');
    tab.terminal.onOutput = (text) {
      if (tab.packet case final packet? when packet.running) {
        unawaited(
          _report(
            widget.transport.write(
              packet,
              Uint8List.fromList(utf8.encode(text)),
            ),
          ),
        );
      }
    };
    tab.terminal.onResize = (cols, rows, _, _) {
      if (tab.packet case final packet? when packet.running) {
        unawaited(_report(widget.transport.resize(packet, cols, rows)));
      }
    };
    tab.decoder = const Utf8Decoder(allowMalformed: true)
        .startChunkedConversion(
          StringConversionSink.fromStringSink(_TerminalSink(tab.terminal)),
        );
    setState(() {
      _tabs.add(tab);
      _active = tab;
      _error = null;
    });
    tab.subscription = widget.transport.open().listen(
      (packet) {
        if (!mounted || !_tabs.contains(tab)) return;
        final previous = tab.packet;
        tab.packet = packet;
        if (packet.bytes.isNotEmpty) tab.decoder?.add(packet.bytes);
        if (previous?.running != packet.running) setState(() {});
        if (_pendingCommand case final command?
            when packet.running &&
                identical(tab, _active) &&
                packet.bytes.isNotEmpty) {
          if (tab.terminal.bracketedPasteMode) {
            _pendingTimer?.cancel();
            _pendingTimer = null;
            _pendingCommand = null;
            unawaited(_paste(tab, command));
          } else {
            _pendingTimer ??= Timer(widget.bracketedPasteTimeout, () {
              if (!mounted ||
                  !identical(tab, _active) ||
                  tab.packet?.running != true) {
                return;
              }
              final pending = _pendingCommand;
              if (pending == null) return;
              _pendingTimer = null;
              _pendingCommand = null;
              unawaited(_paste(tab, pending));
            });
          }
        }
      },
      onError: (Object _) {
        if (mounted) setState(() => _error = 'No se pudo abrir la terminal.');
      },
      onDone: () {
        if (!mounted || !_tabs.contains(tab)) return;
        if (tab.packet case final packet?) {
          setState(
            () => tab.packet = TerminalPacket(
              packet.id,
              packet.projectId,
              false,
              Uint8List(0),
            ),
          );
        }
      },
    );
  }

  Future<void> _report(Future<void> action) async {
    try {
      await action;
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'La terminal no pudo completar la operación.');
      }
    }
  }

  void _handleCommand() {
    final command = widget.commands.value;
    if (command == null) return;
    widget.commands.value = null;
    _pendingTimer?.cancel();
    _pendingTimer = null;
    if (_active case final tab? when tab.packet?.running == true) {
      unawaited(_paste(tab, command));
    } else {
      _pendingCommand = command;
      if (_tabs.isEmpty || _active?.packet?.running == false) _newTab();
    }
  }

  bool _canClearPosixLine(_Tab tab) =>
      !Platform.isWindows &&
      !tab.terminal.isUsingAltBuffer &&
      tab.terminal.bracketedPasteMode;

  Future<void> _paste(_Tab tab, String text) async {
    final command = text.replaceFirst(RegExp(r'[\r\n]+$'), '');
    final multiline = command.contains('\n');
    final bracketed = tab.terminal.bracketedPasteMode;
    if (multiline && !bracketed) {
      if (mounted) {
        setState(
          () => _error =
              'Esta terminal no admite pegado seguro de varias líneas.',
        );
      }
      return;
    }
    final canClearLine = _canClearPosixLine(tab);
    var confirmed = false;
    if (multiline || !canClearLine) {
      final foreground = tab.terminal.isUsingAltBuffer || !bracketed;
      confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => DialogFrame(
              title: multiline
                  ? 'Ejecutar comando de varias líneas'
                  : 'Confirmar ejecución en terminal',
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: WorkspaceLayout.controlGap,
                children: [
                  if (!canClearLine)
                    Notice(
                      compact: true,
                      tone: StatusTone.warning,
                      title: foreground
                          ? 'Puede haber un programa en primer plano o texto sin limpiar en la línea.'
                          : 'No se puede garantizar que la línea esté vacía antes de pegar.',
                    ),
                  SurfaceCard(
                    padding: WorkspaceLayout.inset,
                    child: SelectableText(command, style: BrandTypography.code),
                  ),
                ],
              ),
              actions: [
                IconAction(
                  label: 'Cancelar',
                  icon: Icons.close,
                  onPressed: () => Navigator.pop(context, false),
                ),
                IconAction(
                  label: 'Ejecutar',
                  icon: Icons.play_arrow,
                  filled: true,
                  onPressed: () => Navigator.pop(context, true),
                ),
              ],
            ),
          ) ==
          true;
      if (!confirmed) return;
    }
    if (tab.packet case final packet?
        when mounted && _tabs.contains(tab) && packet.running) {
      // Clear any typed input on idle POSIX shells, then paste and run Enter (FR-043).
      Future<void> run() async {
        if (canClearLine) {
          await widget.transport.write(
            packet,
            Uint8List.fromList([0x05, 0x15]),
          );
        }
        await widget.transport.paste(
          packet,
          command,
          tab.terminal.bracketedPasteMode,
          confirmed,
        );
        if (command.trim().isNotEmpty) {
          await widget.transport.write(packet, Uint8List.fromList([13]));
        }
      }

      await _report(run());
      if (mounted && _tabs.contains(tab)) tab.focus.requestFocus();
    }
  }

  Future<void> _close(_Tab tab) async {
    setState(() {
      _tabs.remove(tab);
      if (identical(_active, tab)) _active = _tabs.lastOrNull;
    });
    await _release(tab);
  }

  Future<void> _release(_Tab tab) async {
    if (tab.packet case final packet?) {
      await _report(widget.transport.close(packet));
    }
    await tab.subscription?.cancel();
    tab.decoder?.close();
    tab.focus.dispose();
  }

  @override
  void dispose() {
    _pendingTimer?.cancel();
    widget.commands.removeListener(_handleCommand);
    for (final tab in _tabs) {
      final packet = tab.packet;
      if (packet != null) {
        unawaited(widget.transport.close(packet).catchError((Object _) {}));
      }
      unawaited(tab.subscription?.cancel());
      tab.decoder?.close();
      tab.focus.dispose();
    }
    super.dispose();
  }

  void _attachOutput() {
    final output = _active?.terminal.buffer.getText().trim();
    if (output == null || output.isEmpty) return;
    widget.onAttachOutput(
      output.length <= 12000 ? output : output.substring(output.length - 12000),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ColoredBox(
      color: palette.card,
      child: Column(
        children: [
          Container(
            color: palette.soft,
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: ChatLayout.navGap,
                      children: [
                        for (final tab in _tabs)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: identical(tab, _active)
                                  ? palette.card
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _active = tab),
                                  style: TextButton.styleFrom(
                                    foregroundColor: identical(tab, _active)
                                        ? palette.ink
                                        : palette.muted,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(8),
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.terminal, size: 15),
                                  label: Text(tab.title),
                                ),
                                IconAction(
                                  compact: true,
                                  borderless: true,
                                  label: 'Cerrar ${tab.title}',
                                  icon: Icons.close,
                                  foreground: palette.muted,
                                  onPressed: () => _close(tab),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconAction(
                  compact: true,
                  borderless: true,
                  label: 'Nueva terminal',
                  onPressed: _newTab,
                  icon: Icons.add,
                ),
              ],
            ),
          ),
          Divider(height: ChatLayout.lineWidth, color: palette.line),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Notice(compact: true, title: error),
            ),
          Expanded(
            child: _tabs.isEmpty
                ? const SizedBox.shrink()
                : IndexedStack(
                    index: _tabs.indexOf(_active!),
                    children: [
                      for (final tab in _tabs)
                        TerminalView(
                          tab.terminal,
                          key: ObjectKey(tab),
                          focusNode: tab.focus,
                          theme: _terminalTheme(context.brand),
                          textStyle: const TerminalStyle(
                            fontFamily: BrandTypography.monospace,
                          ),
                          padding: ChatLayout.cardPadding,
                        ),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: palette.line)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Tooltip(
                message: 'Adjuntar salida',
                child: OutlinedButton.icon(
                  onPressed: _active == null ? null : _attachOutput,
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: const Text('Adjuntar salida al mensaje'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TerminalSink implements StringSink {
  _TerminalSink(this.terminal);
  final Terminal terminal;
  @override
  void write(Object? value) => terminal.write(value.toString());
  @override
  void writeAll(Iterable<Object?> values, [String separator = '']) =>
      write(values.join(separator));
  @override
  void writeCharCode(int charCode) => write(String.fromCharCode(charCode));
  @override
  void writeln([Object? value = '']) => write('$value\n');
}

TerminalTheme _terminalTheme(ColorScheme colors) => TerminalTheme(
  cursor: colors.onSurface,
  selection: colors.primaryContainer,
  foreground: colors.onSurface,
  background: colors.surface,
  black: BrandColors.darkShell,
  white: BrandColors.darkText,
  red: colors.error,
  green: colors.brightness == Brightness.dark
      ? const Color(0xFF9ACA9B)
      : const Color(0xFF275E38),
  yellow: colors.brightness == Brightness.dark
      ? const Color(0xFFF0D281)
      : const Color(0xFF72540C),
  blue: colors.secondary,
  magenta: colors.brightness == Brightness.dark
      ? const Color(0xFFE8B8EF)
      : const Color(0xFF77407F),
  cyan: colors.brightness == Brightness.dark
      ? const Color(0xFFA4D9E2)
      : const Color(0xFF276471),
  brightBlack: colors.onSurfaceVariant,
  brightRed: colors.error,
  brightGreen: colors.brightness == Brightness.dark
      ? const Color(0xFFB6E7B7)
      : const Color(0xFF376D45),
  brightYellow: colors.brightness == Brightness.dark
      ? const Color(0xFFFFE19A)
      : const Color(0xFF85640E),
  brightBlue: colors.secondary,
  brightMagenta: colors.brightness == Brightness.dark
      ? const Color(0xFFF8C8FF)
      : const Color(0xFF914B9A),
  brightCyan: colors.brightness == Brightness.dark
      ? const Color(0xFFC4F0F7)
      : const Color(0xFF35747C),
  brightWhite: BrandColors.paper,
  searchHitBackground: colors.primary,
  searchHitBackgroundCurrent: colors.secondary,
  searchHitForeground: colors.onPrimary,
);
