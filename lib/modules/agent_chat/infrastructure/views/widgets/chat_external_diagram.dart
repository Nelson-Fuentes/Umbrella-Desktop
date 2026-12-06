import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import 'chat_diagram.dart';
import 'chat_svg.dart';

enum ChatDiagramTool {
  graphviz('Graphviz', 'dot', ['-Tsvg']),
  plantuml('PlantUML', 'plantuml', ['-tsvg', '-pipe']);

  const ChatDiagramTool(this.label, this.binary, this.arguments);
  final String label;
  final String binary;
  final List<String> arguments;
}

/// Returns null when a local renderer cannot produce SVG.
typedef ChatDiagramExecutor =
    Future<String?> Function(ChatDiagramTool tool, String source);

typedef _RenderResult = ({String? svg, bool missing});

class ChatExternalDiagram extends StatefulWidget {
  const ChatExternalDiagram({
    super.key,
    required this.source,
    required this.language,
    required this.tool,
    required this.colors,
    required this.fallback,
    this.executor,
  });

  final String source;
  final String language;
  final ChatDiagramTool tool;
  final ChatColors colors;
  final Widget fallback;
  final ChatDiagramExecutor? executor;

  @override
  State<ChatExternalDiagram> createState() => _ChatExternalDiagramState();
}

class _ChatExternalDiagramState extends State<ChatExternalDiagram> {
  static final _cache =
      <(ChatDiagramExecutor, ChatDiagramTool, String), Future<_RenderResult>>{};
  late Future<_RenderResult> _render;
  static const _sourceLimit = 20000;
  String? _mermaid;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ChatExternalDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tool != widget.tool ||
        oldWidget.source != widget.source ||
        oldWidget.executor != widget.executor) {
      _load();
    }
  }

  void _load() {
    final executor = widget.executor ?? _renderLocally;
    final key = (executor, widget.tool, widget.source);
    _mermaid = null;
    if (widget.source.length > _sourceLimit) {
      _render = Future.value((svg: null, missing: false));
      return;
    }
    final render = _cache.remove(key) ?? _execute(executor, key.$2, key.$3);
    _render = render;
    _cache[key] = render;
    unawaited(
      render.then((result) {
        if (result.svg == null && identical(_cache[key], render)) {
          _cache.remove(key);
        }
      }),
    );
    if (_cache.length > 32) _cache.remove(_cache.keys.first);
  }

  static Future<_RenderResult> _execute(
    ChatDiagramExecutor executor,
    ChatDiagramTool tool,
    String source,
  ) async {
    try {
      if (tool == ChatDiagramTool.plantuml &&
          _plantUmlStart.allMatches(source).take(2).length > 1) {
        return (svg: null, missing: false);
      }
      final output = await executor(tool, source);
      final start = output?.indexOf('<svg') ?? -1;
      final end = start < 0 ? -1 : output!.indexOf('</svg>', start);
      final svg = end < 0 ? null : output!.substring(start, end + 6);
      if (tool == ChatDiagramTool.plantuml &&
          svg != null &&
          _plantUmlError.hasMatch(svg)) {
        return (svg: null, missing: false);
      }
      return (svg: svg, missing: output == null && executor != _renderLocally);
    } on _RendererMissing {
      return (svg: null, missing: true);
    } on Exception {
      return (svg: null, missing: false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_RenderResult>(
    future: _render,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return widget.fallback;
      }
      if (snapshot.data?.svg case final svg?) {
        return ChatSvg(
          source: svg,
          colors: widget.colors,
          label: widget.language,
          code: widget.source,
        );
      }

      final source = widget.source;
      final tooLarge = source.length > _sourceLimit;
      final missing = snapshot.data?.missing ?? false;
      if (!tooLarge && !missing && widget.tool == ChatDiagramTool.plantuml) {
        return widget.fallback;
      }
      final fallback = tooLarge || missing
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ChatLayout.tightGap,
              children: [
                widget.fallback,
                Text(
                  tooLarge
                      ? 'El diagrama es demasiado grande para dibujarlo'
                      : 'Instala ${widget.tool.label} para ver este diagrama',
                  style: ChatTypography.caption.copyWith(
                    color: widget.colors.muted,
                  ),
                ),
              ],
            )
          : widget.fallback;
      if (source.length > 8000) return fallback;
      final mermaid = _mermaid ??= switch (widget.tool) {
        ChatDiagramTool.graphviz => _dotToMermaid(source),
        ChatDiagramTool.plantuml => _sequenceToMermaid(source),
      };
      if (mermaid == null || mermaid.length > 8000) return fallback;
      return ChatDiagram(
        source: mermaid,
        colors: widget.colors,
        code: widget.source,
        label: widget.language,
        fallback: fallback,
      );
    },
  );
}

// DOT can load local resources through attributes or HTML-like labels. Quoted
// strings can also build attribute names by concatenation or line continuation.
final _dotExternalResources = RegExp(
  r'<|\b(?:image|imagepath|shapefile|fontpath|stylesheet|fontname)\b'
  r'|"(?:\s|/\*[\s\S]*?\*/|//[^\n]*)*\+|\\\r?\n',
  caseSensitive: false,
);

final _plantUmlStart = RegExp(
  r'^[ \t]*@startuml\b',
  multiLine: true,
  caseSensitive: false,
);
final _plantUmlError = RegExp(
  r'''data-diagram-type=["']ERROR["']|>Syntax Error\?</text>''',
  caseSensitive: false,
);

class _RendererMissing implements Exception {}

const _localRenderLimit = 2;
int _localRenders = 0;
final _waitingRenders = Queue<Completer<void>>();

Future<String?> _renderLocally(ChatDiagramTool tool, String source) async {
  if (tool == ChatDiagramTool.graphviz &&
      _dotExternalResources.hasMatch(source)) {
    return null;
  }
  if (_localRenders < _localRenderLimit) {
    _localRenders++;
  } else {
    final slot = Completer<void>();
    _waitingRenders.addLast(slot);
    await slot.future;
  }
  try {
    return await _runRenderer(tool, source);
  } finally {
    if (_waitingRenders.isEmpty) {
      _localRenders--;
    } else {
      _waitingRenders.removeFirst().complete();
    }
  }
}

Future<String?> _runRenderer(ChatDiagramTool tool, String source) async {
  // setsid isolates the renderer and its children in a Linux process group.
  // Without the Linux helpers, Dart can only kill the direct child.
  const setsid = '/usr/bin/setsid';
  const kill = '/bin/kill';
  final useGroup =
      Platform.isLinux && File(setsid).existsSync() && File(kill).existsSync();
  final Process process;
  try {
    process = await Process.start(
      useGroup ? setsid : tool.binary,
      [if (useGroup) tool.binary, ...tool.arguments],
      runInShell: false,
      environment: tool == ChatDiagramTool.plantuml
          ? {'PLANTUML_SECURITY_PROFILE': 'SANDBOX'}
          : null,
    );
  } on ProcessException catch (error) {
    if (error.errorCode == 2) {
      throw _RendererMissing();
    }
    rethrow;
  }

  Future<String> collect() async {
    const outputLimit = 1024 * 1024;
    final bytes = <int>[];
    await for (final chunk in process.stdout) {
      if (bytes.length + chunk.length > outputLimit) {
        throw const FormatException('SVG output exceeds limit');
      }
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }

  Future<void> send() async {
    process.stdin.add(utf8.encode(source));
    await process.stdin.close();
  }

  try {
    final results = await Future.wait<Object?>([
      collect(),
      process.stderr.drain<void>(),
      process.exitCode,
      send(),
    ], eagerError: true).timeout(const Duration(seconds: 10));
    if (useGroup && results[2] == 127) throw _RendererMissing();
    return results[2] == 0 ? results[0] as String? : null;
  } on _RendererMissing {
    rethrow;
  } on Exception {
    if (useGroup) {
      try {
        await Process.run(kill, ['-KILL', '--', '-${process.pid}']);
      } on ProcessException {
        // Fall back to killing the direct child.
      }
    }
    process.kill(ProcessSignal.sigkill);
    final exit = await process.exitCode;
    if (useGroup && exit == 127) throw _RendererMissing();
    return null;
  }
}

const _dotQuoted = r'"(?:\\.|[^"\\])*"';
const _dotId = '(?:$_dotQuoted|[\\w.]+)';
final _dotHeader = RegExp(
  '^\\s*(?:strict\\s+)?(digraph|graph)(?:\\s+$_dotId)?\\s*\\{([\\s\\S]*)\\}\\s*\$',
  caseSensitive: false,
);
final _dotStatement = RegExp(
  '($_dotId)((?:\\s*(?:->|--)\\s*$_dotId)*)\\s*'
  '(?:\\[((?:$_dotQuoted|[^\\]"])*?)\\])?',
);
final _dotTarget = RegExp('(->|--)\\s*($_dotId)');
final _dotLabel = RegExp('(?:^|[\\s,;])label\\s*=\\s*($_dotId)');
final _dotDirection = RegExp(
  r'rankdir\s*=\s*(?:(TB|BT|LR|RL)\b|"(TB|BT|LR|RL)")',
  caseSensitive: false,
);
final _dotSeparator = RegExp(r'(?:\s|;|//[^\n]*|#[^\n]*|/\*[\s\S]*?\*/)+');

String _withoutQuotes(String text) =>
    text.startsWith('"') ? text.substring(1, text.length - 1) : text;

// These characters can close labels, start markup or split Mermaid statements.
String _label(String text) => text
    .replaceAll(r'\n', ' ')
    .replaceAll(RegExp(r'''[\x00-\x1f"'<>\[\]{}|;:#&%`\\]'''), ' ')
    .trim();

String? _dotToMermaid(String source) {
  final graph = _dotHeader.firstMatch(source);
  if (graph == null) return null;
  final directed = graph[1]!.toLowerCase() == 'digraph';
  final body = graph[2]!;
  final nodes = <String, String>{};
  final labels = <String, String>{};
  final edges = <String>[];
  var direction = 'TB';
  var offset = 0;

  String node(String raw) {
    final name = _withoutQuotes(raw);
    return nodes.putIfAbsent(name, () => 'n${nodes.length}');
  }

  while (offset < body.length) {
    offset = _dotSeparator.matchAsPrefix(body, offset)?.end ?? offset;
    if (offset == body.length) break;
    final rank = _dotDirection.matchAsPrefix(body, offset);
    if (rank != null) {
      direction = (rank[1] ?? rank[2])!.toUpperCase();
      offset = rank.end;
      continue;
    }
    final statement = _dotStatement.matchAsPrefix(body, offset);
    if (statement == null) return null;
    offset = statement.end;
    final name = statement[1]!;
    final attrs = statement[3] ?? '';
    final targets = _dotTarget.allMatches(statement[2]!);
    if (targets.isEmpty && const {'graph', 'node', 'edge'}.contains(name)) {
      if (name == 'graph') {
        final rank = _dotDirection.firstMatch(attrs);
        if (rank != null) direction = (rank[1] ?? rank[2])!.toUpperCase();
      }
      continue;
    }
    final rawLabel = _dotLabel.firstMatch(attrs)?[1];
    final label = rawLabel == null ? null : _label(_withoutQuotes(rawLabel));
    var from = node(name);
    if (targets.isEmpty && label != null) labels[from] = label;
    for (final target in targets) {
      if ((target[1] == '->') != directed) return null;
      final to = node(target[2]!);
      final arrow = directed ? '-->' : '---';
      final caption = label == null || label.isEmpty ? '' : '|$label|';
      edges.add('$from $arrow$caption $to');
      from = to;
    }
  }

  if (nodes.isEmpty) return null;
  return [
    'flowchart $direction',
    for (final entry in nodes.entries)
      '${entry.value}["${labels[entry.value] ?? _label(entry.key)}"]',
    ...edges,
  ].join('\n');
}

final _sequenceParticipant = RegExp(
  r'^(participant|actor)\s+("[^"]+"|[\w.]+)(?:\s+as\s+("[^"]+"|[\w.]+))?$',
);
final _sequenceMessage = RegExp(
  r'^([\w.]+)\s*(--?>|<--?)\s*([\w.]+)\s*:\s*(.+)$',
);

String? _sequenceToMermaid(String source) {
  final names = <String, String>{};
  final declarations = <String, String>{};
  final messages = <String>[];

  String participant(String name) =>
      names.putIfAbsent(name, () => 'p${names.length}');

  for (final line
      in const LineSplitter().convert(source).map((line) => line.trim())) {
    if (line.isEmpty ||
        line.startsWith("'") ||
        line == '@startuml' ||
        line == '@enduml') {
      continue;
    }
    final declaration = _sequenceParticipant.firstMatch(line);
    if (declaration != null) {
      final first = declaration[2]!;
      final second = declaration[3];
      final quotedSecond = second?.startsWith('"') ?? false;
      final name = _withoutQuotes(quotedSecond ? first : second ?? first);
      final label = _label(_withoutQuotes(quotedSecond ? second! : first));
      final id = participant(name);
      declarations[id] = '${declaration[1]} $id as $label';
      continue;
    }
    final message = _sequenceMessage.firstMatch(line);
    if (message == null) return null;
    final left = participant(message[1]!);
    final right = participant(message[3]!);
    final arrow = message[2]!;
    final (from, to) = arrow.startsWith('<') ? (right, left) : (left, right);
    final mermaidArrow = arrow.contains('--') ? '-->>' : '->>';
    messages.add('$from$mermaidArrow$to: ${_label(message[4]!)}');
  }

  if (messages.isEmpty) return null;
  return [
    'sequenceDiagram',
    for (final entry in names.entries)
      declarations[entry.value] ??
          'participant ${entry.value} as ${_label(entry.key)}',
    ...messages,
  ].join('\n');
}
