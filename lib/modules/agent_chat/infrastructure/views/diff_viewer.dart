import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../application/changes_controller.dart';
import '../../../../shared/widgets/markdown/markdown_preview.dart';

enum DiffMode { inline, split, preview, source }

typedef DiffLoader = Future<ChangeData> Function(DiffMode mode, int chunk);

class DiffViewer extends StatefulWidget {
  const DiffViewer({
    super.key,
    required this.change,
    required this.load,
    required this.colors,
    this.repository,
    this.approve,
    this.pendingStatus,
    this.onBack,
    this.initialMode = DiffMode.inline,
  });

  final SessionFileChange change;
  final DiffLoader load;
  final ChatColors colors;
  final String? repository;
  final VoidCallback? approve;
  final String? pendingStatus;
  final VoidCallback? onBack;
  final DiffMode initialMode;

  @override
  State<DiffViewer> createState() => _DiffViewerState();
}

class _DiffViewerState extends State<DiffViewer> {
  static const _rowHeight = 22.0;
  static const _endPadding = 8.0;
  final _scroll = ScrollController();
  // Alto de cada elemento de la lista del diff; crece con las líneas largas.
  List<double> _heights = const [];
  (List<dynamic>, double, TextStyle, TextScaler)? _heightsKey;
  late DiffMode _mode = widget.initialMode;
  ChangeData? _data;
  bool _loading = true;
  bool _failed = false;
  int _request = 0;
  int _chunk = 0;
  DiffMode _returnMode = DiffMode.inline;
  ({String side, int line})? _lastLine;
  double? _previewStart;

  @override
  void initState() {
    super.initState();
    unawaited(_load(_mode, 0));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  ({String side, int line})? _anchor() {
    if (!_scroll.hasClients || _data == null) return null;
    var item = 0;
    var bottom = 0.0;
    while (item < _heights.length &&
        (bottom += _heights[item]) <= _scroll.offset) {
      item++;
    }
    final index = item + (_mode == DiffMode.split ? -1 : 0);
    final rows = _rows(_data!, _mode);
    if (index < 0 || index >= rows.length) return null;
    final row = rows[index];
    final lines = _mode == DiffMode.split ? row as List : [row];
    for (final side in ['new_line', 'old_line']) {
      for (final line in lines) {
        if (line case final Map data when data[side] is int) {
          return (side: side, line: data[side] as int);
        }
      }
    }
    return null;
  }

  List<dynamic> _rows(ChangeData data, DiffMode mode) => switch (mode) {
    DiffMode.inline => data['inline'] as List? ?? const [],
    DiffMode.split => data['split'] as List? ?? const [],
    _ => const [],
  };

  Future<void> _load(DiffMode mode, int chunk) async {
    final request = ++_request;
    final anchor = chunk == _chunk
        ? _anchor() ??
              (_scroll.hasClients && _scroll.offset == _previewStart
                  ? _lastLine
                  : null)
        : null;
    _lastLine = anchor;
    _previewStart = null;
    final fraction =
        _scroll.hasClients &&
            _scroll.position.maxScrollExtent > 0 &&
            chunk == _chunk
        ? _scroll.offset / _scroll.position.maxScrollExtent
        : 0.0;
    setState(() {
      _loading = true;
      _failed = false;
      _mode = mode;
      _chunk = chunk;
    });
    try {
      final data = await widget.load(mode, chunk);
      if (!mounted || request != _request) return;
      setState(() {
        _data = data;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients || request != _request) return;
        final rows = _rows(data, mode);
        final target = anchor == null
            ? -1
            : rows.indexWhere((row) {
                final lines = mode == DiffMode.split ? row as List : [row];
                return lines.any(
                  (line) => line is Map && line[anchor.side] == anchor.line,
                );
              });
        final extent = _scroll.position.maxScrollExtent;
        final offset = target < 0
            ? extent * fraction
            : _heights
                  .take(target + (mode == DiffMode.split ? 1 : 0))
                  .fold(0.0, (sum, height) => sum + height);
        _scroll.jumpTo(offset.clamp(0, extent).toDouble());
        if (mode == DiffMode.preview || mode == DiffMode.source) {
          _previewStart = _scroll.offset;
        }
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final change = widget.change;
    final data = _data;
    final next = data?['next_chunk'] as int?;
    final reason = data?['reason'] as String?;
    return ColoredBox(
      color: colors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: colors.card,
              border: Border(bottom: BorderSide(color: colors.line)),
            ),
            child: Row(
              spacing: WorkspaceLayout.controlGap,
              children: [
                if (widget.onBack != null)
                  IconAction(
                    label: 'Volver a la lista',
                    icon: Icons.arrow_back,
                    borderless: true,
                    onPressed: widget.onBack,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Tooltip(
                        message: change.path,
                        child: Text(
                          change.path,
                          style: ChatTypography.emphasized.copyWith(
                            color: colors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Wrap(
                        spacing: WorkspaceLayout.controlGap,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (change.added != null)
                            Text(
                              '+${change.added} −${change.removed}',
                              style: _mono.copyWith(color: colors.muted),
                            ),
                          if (widget.pendingStatus case final pendingStatus?)
                            StatusChip(
                              label: pendingStatus,
                              tone: StatusTone.warning,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.approve != null)
                  FilledButton.icon(
                    onPressed: widget.approve,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Aprobar'),
                  ),
                IconAction(
                  label: _mode == DiffMode.source
                      ? 'Volver al visor'
                      : 'Abrir el archivo completo',
                  icon: _mode == DiffMode.source
                      ? Icons.compare
                      : Icons.open_in_full,
                  onPressed: _loading
                      ? null
                      : () {
                          if (_mode == DiffMode.source) {
                            unawaited(_load(_returnMode, _chunk));
                          } else {
                            _returnMode = _mode;
                            unawaited(_load(DiffMode.source, _chunk));
                          }
                        },
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: colors.background,
              border: Border(bottom: BorderSide(color: colors.line)),
            ),
            child: Wrap(
              spacing: 4,
              children: [
                for (final (mode, label, icon) in const [
                  (DiffMode.inline, 'Modificaciones', Icons.view_headline),
                  (DiffMode.split, 'Dos versiones', Icons.view_column_outlined),
                  (DiffMode.preview, 'Vista previa', Icons.visibility_outlined),
                ])
                  TextButton.icon(
                    onPressed: _loading
                        ? null
                        : () => unawaited(_load(mode, _chunk)),
                    style: TextButton.styleFrom(
                      foregroundColor: _mode == mode
                          ? colors.ink
                          : colors.muted,
                      backgroundColor: _mode == mode
                          ? colors.selected
                          : Colors.transparent,
                      shape: const RoundedRectangleBorder(
                        borderRadius: WorkspaceLayout.actionRadius,
                      ),
                    ),
                    icon: Icon(icon, size: 16),
                    label: Text(label),
                  ),
              ],
            ),
          ),
          if (!_loading &&
              !_failed &&
              (reason != null || data?['large'] == true))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Notice(
                compact: true,
                tone: StatusTone.neutral,
                title:
                    reason ??
                    'Archivo grande. Comparación por tramos de bytes.',
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(
                    child: Padding(
                      padding: WorkspaceLayout.cardPadding,
                      child: StateCard.loading(
                        title: 'Cargando…',
                        compact: true,
                      ),
                    ),
                  )
                : _failed
                ? Center(
                    child: Padding(
                      padding: WorkspaceLayout.cardPadding,
                      child: StateCard.error(
                        title: 'No se pudo cargar el archivo',
                        actions: [
                          IconAction(
                            label: 'Reintentar la carga',
                            icon: Icons.refresh,
                            onPressed: () => _load(_mode, _chunk),
                          ),
                        ],
                      ),
                    ),
                  )
                : _content(data!),
          ),
          if (!_loading && !_failed && (_chunk > 0 || next != null))
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconAction(
                  label: 'Tramo anterior',
                  icon: Icons.chevron_left,
                  onPressed: _chunk == 0
                      ? null
                      : () => _load(_mode, _chunk - 1),
                ),
                Text('Tramo ${_chunk + 1}', style: _mono),
                IconAction(
                  label: 'Tramo siguiente',
                  icon: Icons.chevron_right,
                  onPressed: next == null ? null : () => _load(_mode, next),
                ),
              ],
            ),
        ],
      ),
    );
  }

  TextStyle get _mono => ChatTypography.caption.copyWith(
    fontFamily: BrandTypography.monospace,
    color: widget.colors.ink,
  );

  Widget _content(ChangeData data) {
    final colors = widget.colors;
    if (_mode == DiffMode.preview || _mode == DiffMode.source) {
      final text = data['text'] as String?;
      if (text == null) return const SizedBox.shrink();
      return SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.all(20),
        child: _mode == DiffMode.preview && data['markdown'] == true
            ? MarkdownPreview(
                text: text,
                colors: colors,
                path: widget.change.path,
                repository: widget.repository,
              )
            : SelectableText(text, style: _mono),
      );
    }
    final rows = _rows(data, _mode);
    final split = _mode == DiffMode.split;
    return SelectionArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          _measure(context, rows, split, constraints.maxWidth);
          return ListView.builder(
            controller: _scroll,
            itemExtentBuilder: (index, _) =>
                index < _heights.length ? _heights[index] : null,
            itemCount: _heights.length,
            itemBuilder: (_, index) {
              if (!split) return _line(rows[index] as ChangeData, null);
              if (index == 0) {
                return Row(
                  children: [
                    Expanded(child: Text('  Anterior', style: _mono)),
                    Expanded(child: Text('  Nueva', style: _mono)),
                  ],
                );
              }
              final pair = rows[index - 1] as List;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _line(pair[0] as ChangeData?, 'old_line')),
                  Container(width: 1, color: colors.line),
                  Expanded(child: _line(pair[1] as ChangeData?, 'new_line')),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _measure(
    BuildContext context,
    List<dynamic> rows,
    bool split,
    double width,
  ) {
    final style = DefaultTextStyle.of(context).style.merge(_mono);
    final scaler = MediaQuery.textScalerOf(context);
    final key = (rows, width, style, scaler);
    if (_heightsKey == key) return;
    _heightsKey = key;
    // Columnas de números y signo que no son texto (ver `_line`).
    final room = split ? (width - 1) / 2 - 45 - 16 : width - 90 - 16;
    final available = room > _endPadding ? room - _endPadding : 1.0;
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    );
    Size size(String text, [double maxWidth = double.infinity]) {
      painter
        ..text = TextSpan(text: text, style: style)
        ..layout(maxWidth: maxWidth);
      return painter.size;
    }

    final single = size('M');
    final ascii = RegExp(r'^[ -~]*$');
    double height(Object? line) {
      final text = line is Map ? line['text'] as String? ?? '' : '';
      // La fuente es monoespaciada: solo se miden las líneas que pueden saltar.
      if (ascii.hasMatch(text) && text.length * single.width <= available) {
        return _rowHeight;
      }
      final extra = size(text, available).height - single.height;
      return _rowHeight + (extra > 0 ? extra : 0);
    }

    _heights = [
      if (split) _rowHeight,
      for (final row in rows)
        if (split)
          (row as List)
              .map(height)
              .fold(_rowHeight, (most, value) => value > most ? value : most)
        else
          height(row),
    ];
    painter.dispose();
  }

  Widget _line(ChangeData? line, String? side) {
    final colors = widget.colors;
    final kind = line?['kind'];
    final shade = switch (kind) {
      'added' => colors.successBackground,
      'removed' => colors.dangerBackground,
      _ => colors.card,
    };
    return ColoredBox(
      color: shade,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final column in side == null ? ['old_line', 'new_line'] : [side])
            SizedBox(
              width: 45,
              child: Text(
                '${line?[column] ?? ''}',
                textAlign: TextAlign.center,
                style: _mono.copyWith(color: colors.muted),
              ),
            ),
          SizedBox(
            width: 16,
            child: Text(
              kind == 'added'
                  ? '+'
                  : kind == 'removed'
                  ? '−'
                  : '',
              style: _mono,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: _endPadding),
              child: Text(line?['text'] as String? ?? '', style: _mono),
            ),
          ),
        ],
      ),
    );
  }
}
