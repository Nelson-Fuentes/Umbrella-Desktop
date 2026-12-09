import 'dart:async';
import 'dart:math' as math;

// The renderer provides a bridge from Flutter's legacy theme.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as native;
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/gestures.dart'
    show
        EagerGestureRecognizer,
        PointerPanZoomUpdateEvent,
        PointerScrollEvent,
        PointerSignalEvent,
        kPrimaryButton;
import 'package:material_ui/material_ui.dart';
import 'package:mermaid_core/mermaid_core.dart' as mermaid;
import 'package:mermaid_flutter/mermaid_flutter.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/screen_header.dart';
import '../../../../../shared/widgets/surface_card.dart';
import 'chat_code.dart';

class ChatDiagram extends StatefulWidget {
  const ChatDiagram({
    super.key,
    required this.source,
    required this.colors,
    this.label = 'Mermaid',
    this.code,
    this.fallback,
    this.preview = false,
  });

  final String label;
  final String? code;
  final Widget? fallback;
  final bool preview;

  final String source;
  final ChatColors colors;

  @override
  State<ChatDiagram> createState() => _ChatDiagramState();
}

class _ChatDiagramState extends State<ChatDiagram> {
  mermaid.RenderScene? _scene;
  mermaid.FlowGraph? _repositoryGraph;
  bool _showCode = false;
  String? _failure;

  static const _previewTypes = {
    mermaid.DiagramType.flowchart,
    mermaid.DiagramType.sequence,
    mermaid.DiagramType.stateDiagram,
  };

  static const _supported = {
    mermaid.DiagramType.flowchart,
    mermaid.DiagramType.sequence,
    mermaid.DiagramType.classDiagram,
    mermaid.DiagramType.stateDiagram,
    mermaid.DiagramType.er,
    mermaid.DiagramType.pie,
    mermaid.DiagramType.gantt,
    mermaid.DiagramType.journey,
    mermaid.DiagramType.mindmap,
    mermaid.DiagramType.timeline,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _parse();
  }

  @override
  void didUpdateWidget(covariant ChatDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.colors != widget.colors ||
        oldWidget.preview != widget.preview) {
      _parse();
    }
  }

  void _parse() {
    _scene = null;
    _repositoryGraph = null;
    _failure = 'La sintaxis Mermaid no se pudo interpretar.';
    final source = widget.source;
    if (source.length > 8000 || '\n'.allMatches(source).length > 120) {
      _failure = 'El diagrama supera el tamaño admitido.';
      return;
    }
    final type = mermaid.detectDiagramType(source);
    if (!(widget.preview ? _previewTypes : _supported).contains(type)) {
      _failure = 'Tipo de diagrama no admitido.';
      return;
    }
    try {
      if (type == mermaid.DiagramType.flowchart) {
        final graph = mermaid.parseFlowchart(source);
        if (_usesRepositoryLayout(graph)) {
          _repositoryGraph = graph;
          return;
        }
      }
      final theme = MaterialMermaidTheme.fromTheme(native.Theme.of(context));
      final scene = mermaid.Mermaid(
        measurer: const FlutterTextMeasurer(),
        theme: theme,
      ).render(source);
      if (scene.size.width.isFinite &&
          scene.size.height.isFinite &&
          scene.size.width > 0 &&
          scene.size.height > 0) {
        _scene = type == mermaid.DiagramType.flowchart
            ? mermaid.RenderScene(
                size: scene.size,
                background: scene.background,
                nodes: scene.nodes.map(_roundFlowchartBoxes).toList(),
              )
            : scene;
      }
    } on Exception {
      // While streaming a partial expression, preserve the original source.
    } on Error {
      // A layout error must not hide the rest of the response.
    }
  }

  @override
  Widget build(BuildContext context) {
    final canDraw = _scene != null || _repositoryGraph != null;
    if (!canDraw && widget.fallback != null) return widget.fallback!;
    final colors = widget.colors;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    style: ChatTypography.section.copyWith(color: colors.muted),
                  ),
                ),
                Wrap(
                  spacing: ChatLayout.navGap,
                  children: [
                    if (canDraw)
                      IconAction(
                        label: _showCode ? 'Ver diagrama' : 'Ver código',
                        icon: _showCode
                            ? Icons.account_tree_outlined
                            : Icons.code,
                        compact: true,
                        borderless: true,
                        foreground: colors.ink,
                        onPressed: () => setState(() => _showCode = !_showCode),
                      ),
                    IconAction(
                      label: 'Copiar',
                      icon: Icons.copy,
                      compact: true,
                      borderless: true,
                      foreground: colors.ink,
                      onPressed: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(text: widget.code ?? widget.source),
                        ),
                      ),
                    ),
                    if (canDraw && !_showCode)
                      IconAction(
                        compact: true,
                        borderless: true,
                        label: 'Ver diagrama a pantalla completa',
                        foreground: colors.ink,
                        onPressed: _fullScreen,
                        icon: Icons.fullscreen,
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: ChatLayout.lineWidth, color: colors.line),
          Padding(
            padding: const EdgeInsets.all(12),
            child: canDraw && !_showCode
                ? _viewer()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: ChatLayout.tightGap,
                    children: [
                      if (!canDraw)
                        Text(
                          widget.preview
                              ? _failure!
                              : 'No se pudo dibujar este diagrama Mermaid.',
                          style: ChatTypography.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ChatCode(
                        source: widget.code ?? widget.source,
                        language: widget.label.toLowerCase(),
                        colors: colors,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _viewer({bool expanded = false}) => _DiagramViewport(
    scene: _scene,
    repositoryGraph: _repositoryGraph,
    colors: widget.colors,
    expanded: expanded,
  );

  void _fullScreen() {
    final theme = Theme.of(context);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => Theme(
          data: theme,
          child: Dialog.fullscreen(
            backgroundColor: widget.colors.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  compact: true,
                  title: 'Diagrama ${widget.label}',
                  actions: [
                    IconAction(
                      label: 'Copiar',
                      icon: Icons.copy,
                      onPressed: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(text: widget.code ?? widget.source),
                        ),
                      ),
                    ),
                    IconAction(
                      label: 'Cerrar pantalla completa',
                      onPressed: () => Navigator.pop(context),
                      icon: Icons.close,
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: ChatLayout.cardPadding,
                    child: _viewer(expanded: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

mermaid.SceneNode _roundFlowchartBoxes(mermaid.SceneNode node) =>
    switch (node) {
      mermaid.SceneGroup group => mermaid.SceneGroup(
        id: group.id,
        role: group.role,
        semanticLabel: group.semanticLabel,
        link: group.link,
        tooltip: group.tooltip,
        edge: group.edge,
        children: group.children.map(_roundFlowchartBoxes).toList(),
      ),
      mermaid.SceneShape(
        paintRole: mermaid.ScenePaintRole.nodeBody,
        geometry: mermaid.RectGeometry(:final rect, rx: 0, ry: 0),
      ) =>
        node.copyWith(
          geometry: mermaid.RectGeometry(
            rect,
            rx: DiagramLayout.nodeRadius,
            ry: DiagramLayout.nodeRadius,
          ),
        ),
      _ => node,
    };

class _DiagramViewport extends StatefulWidget {
  const _DiagramViewport({
    required this.scene,
    required this.repositoryGraph,
    required this.colors,
    required this.expanded,
  });

  final mermaid.RenderScene? scene;
  final mermaid.FlowGraph? repositoryGraph;
  final ChatColors colors;
  final bool expanded;

  @override
  State<_DiagramViewport> createState() => _DiagramViewportState();
}

class _DiagramViewportState extends State<_DiagramViewport> {
  double _zoom = 1;
  Offset _offset = Offset.zero;

  // Inline, the diagram never shrinks below its fitted size and the wheel keeps
  // scrolling the chat. Full screen allows free pan and zoom.
  double get _minZoom => widget.expanded ? .5 : 1;
  bool get _canPan => widget.expanded || _zoom > 1;

  void _zoomBy(double factor) => setState(() {
    final next = (_zoom * factor).clamp(_minZoom, DiagramLayout.maxZoom);
    _offset *= next / _zoom;
    _zoom = next;
    if (!widget.expanded && _zoom == 1) _offset = Offset.zero;
  });

  void _onSignal(PointerSignalEvent signal) {
    if (signal is! PointerScrollEvent) return;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      if (signal.scrollDelta.dy == 0) return;
      _zoomBy(
        signal.scrollDelta.dy < 0
            ? DiagramLayout.zoomStep
            : 1 / DiagramLayout.zoomStep,
      );
    } else {
      final delta = signal.scrollDelta;
      setState(
        () => _offset -= keyboard.isShiftPressed && delta.dx == 0
            ? Offset(delta.dy, 0)
            : delta,
      );
    }
  }

  void _onTrackpad(PointerPanZoomUpdateEvent event) =>
      setState(() => _offset += event.panDelta);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.maxWidth;
      if (width <= 0) return const SizedBox.shrink();
      final graph = widget.repositoryGraph;
      final repository = graph == null
          ? null
          : _RepositoryDiagramLayout(
              graph,
              math.max(width, DiagramLayout.nodeWidth * .8),
              widget.colors,
            );
      final scene = widget.scene;
      final natural =
          repository?.size ?? Size(scene!.size.width, scene.size.height);
      final limit = widget.expanded
          ? math.max(1.0, bounds.maxHeight - kToolbarHeight * 2)
          : repository?.size.height ?? DiagramLayout.viewportHeight;
      final fit = math.min(
        widget.expanded ? 2.0 : 1.0,
        math.min(width / natural.width, limit / natural.height),
      );
      final height = widget.expanded ? limit : natural.height * fit;
      final drawing = CustomPaint(
        size: natural,
        painter: repository == null
            ? ScenePainter(scene!)
            : RepositoryDiagramPainter._(repository, widget.colors),
      );
      return Column(
        children: [
          SizedBox(
            width: width,
            height: height,
            child: ClipRect(
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  if (_canPan)
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer
                        >(
                          () => EagerGestureRecognizer(
                            allowedButtonsFilter: (buttons) =>
                                buttons == kPrimaryButton,
                          ),
                          (_) {},
                        ),
                },
                child: Listener(
                  onPointerSignal: widget.expanded ? _onSignal : null,
                  onPointerPanZoomUpdate: widget.expanded ? _onTrackpad : null,
                  onPointerMove: !_canPan
                      ? null
                      : (event) {
                          if (event.buttons == kPrimaryButton) {
                            setState(() => _offset += event.delta);
                          }
                        },
                  child: Stack(
                    children: [
                      Positioned(
                        left: (width - natural.width) / 2,
                        top: (height - natural.height) / 2,
                        width: natural.width,
                        height: natural.height,
                        child: Transform.translate(
                          offset: _offset,
                          child: Transform.scale(
                            scale: fit * _zoom,
                            child: drawing,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (widget.expanded)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SurfaceCard(
                padding: WorkspaceLayout.inset,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: ChatLayout.navGap,
                  children: [
                    IconAction(
                      borderless: true,
                      label: 'Alejar diagrama',
                      onPressed: _zoom <= _minZoom
                          ? null
                          : () => _zoomBy(1 / DiagramLayout.zoomStep),
                      icon: Icons.remove,
                    ),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${(fit * _zoom * 100).round()} % · Ctrl + rueda para zoom',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: ChatTypography.caption.copyWith(
                            color: widget.colors.muted,
                          ),
                        ),
                      ),
                    ),
                    IconAction(
                      borderless: true,
                      label: 'Acercar diagrama',
                      onPressed: _zoom >= DiagramLayout.maxZoom
                          ? null
                          : () => _zoomBy(DiagramLayout.zoomStep),
                      icon: Icons.add,
                    ),
                    IconAction(
                      borderless: true,
                      label: 'Ajustar diagrama',
                      onPressed: () => setState(() {
                        _zoom = 1;
                        _offset = Offset.zero;
                      }),
                      icon: Icons.fit_screen_outlined,
                    ),
                  ],
                ),
              ),
            )
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: ChatLayout.navGap,
              children: [
                IconAction(
                  compact: true,
                  borderless: true,
                  label: 'Alejar diagrama',
                  onPressed: _zoom <= _minZoom
                      ? null
                      : () => _zoomBy(1 / DiagramLayout.zoomStep),
                  icon: Icons.zoom_out,
                ),
                IconAction(
                  compact: true,
                  borderless: true,
                  label: 'Ajustar diagrama',
                  onPressed: () => setState(() {
                    _zoom = 1;
                    _offset = Offset.zero;
                  }),
                  icon: Icons.fit_screen_outlined,
                ),
                IconAction(
                  compact: true,
                  borderless: true,
                  label: 'Acercar diagrama',
                  onPressed: _zoom >= DiagramLayout.maxZoom
                      ? null
                      : () => _zoomBy(DiagramLayout.zoomStep),
                  icon: Icons.zoom_in,
                ),
              ],
            ),
        ],
      );
    },
  );
}

bool _usesRepositoryLayout(mermaid.FlowGraph graph) {
  if (graph.direction != mermaid.FlowDirection.tb ||
      graph.edges.length < 2 ||
      graph.edges.length > 4 ||
      graph.nodes.length != graph.edges.length + 1 ||
      graph.subgraphs.isNotEmpty ||
      graph.title != null ||
      graph.classDefs.isNotEmpty) {
    return false;
  }
  final root = graph.edges.first.from;
  return graph.nodes[root]!.label.text.contains('\n') &&
      graph.nodes.values.every(
        (node) =>
            node.shape == mermaid.FlowNodeShape.rect &&
            node.icon == null &&
            node.styles.isEmpty &&
            node.classes.isEmpty &&
            !node.markdown &&
            !node.label.lines
                .expand((line) => line)
                .any((span) => span.bold || span.italic),
      ) &&
      graph.edges.map((edge) => edge.to).toSet().length == graph.edges.length &&
      graph.edges.every(
        (edge) =>
            edge.from == root &&
            edge.to != root &&
            edge.headFrom == mermaid.ArrowHead.none &&
            edge.headTo == mermaid.ArrowHead.point &&
            edge.stroke == mermaid.EdgeStroke.normal &&
            edge.styles.isEmpty &&
            edge.interpolate == null &&
            edge.minLen == 1 &&
            edge.label != null &&
            edge.label!.text.isNotEmpty &&
            edge.label!.text.length <= 20 &&
            !edge.label!.text.contains('\n'),
      );
}

class _RepositoryDiagramLayout {
  _RepositoryDiagramLayout(
    mermaid.FlowGraph graph,
    double available,
    ChatColors colors,
  ) {
    const inset = DiagramLayout.inset;
    const gap = DiagramLayout.nodeGap;
    final edges = graph.edges;
    vertical = available < DiagramLayout.nodeWidth * 3;
    final width = math.min(
      available,
      DiagramLayout.nodeWidth * edges.length +
          gap * (edges.length - 1) +
          inset * 2,
    );
    final rootWidth = math.min(DiagramLayout.rootWidth, width - inset * 2);
    root = _DiagramCard(
      graph.nodes[edges.first.from]!.label.text,
      rootWidth,
      colors,
    );
    root.place((width - rootWidth) / 2, inset);
    final lane = vertical ? math.min(DiagramLayout.labelLane, width / 3) : 0.0;
    final childWidth = vertical
        ? width - lane - inset * 2
        : (width - inset * 2 - gap * (edges.length - 1)) / edges.length;
    final firstY = root.rect.bottom + DiagramLayout.rankGap;
    var bottom = firstY;
    for (final (index, edge) in edges.indexed) {
      final child = _DiagramCard(
        graph.nodes[edge.to]!.label.text,
        childWidth,
        colors,
      );
      child.place(
        vertical ? inset + lane : inset + index * (childWidth + gap),
        vertical ? bottom : firstY,
      );
      children.add(child);
      labels.add(
        _DiagramLine(
          edge.label!.text,
          ChatTypography.caption.copyWith(color: colors.muted),
        ),
      );
      bottom = vertical
          ? child.rect.bottom + gap
          : math.max(bottom, child.rect.bottom);
    }
    if (!vertical) {
      for (final child in children) {
        child.rect = Rect.fromLTRB(
          child.rect.left,
          child.rect.top,
          child.rect.right,
          bottom,
        );
      }
    }
    size = Size(width, bottom + (vertical ? inset - gap : inset));
  }

  late final bool vertical;
  late final Size size;
  late final _DiagramCard root;
  final children = <_DiagramCard>[];
  final labels = <_DiagramLine>[];
}

class _DiagramLine {
  _DiagramLine(String text, TextStyle style)
    : painter = (TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout());

  final TextPainter painter;

  void paint(Canvas canvas, double x, double y, double maxWidth) {
    final scale = math.min(1.0, maxWidth / math.max(1, painter.width));
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }
}

class _DiagramCard {
  _DiagramCard(this.label, this.width, ChatColors colors) {
    for (final (index, paragraph) in label.split('\n').indexed) {
      final style =
          (index == 0 ? ChatTypography.emphasized : ChatTypography.caption)
              .copyWith(color: index == 0 ? colors.ink : colors.muted);
      var current = '';
      for (final word in paragraph.split(RegExp(r'\s+'))) {
        final next = current.isEmpty ? word : '$current $word';
        final line = _DiagramLine(next, style);
        if (current.isNotEmpty && line.painter.width > contentWidth) {
          lines.add(_DiagramLine(current, style));
          current = word;
        } else {
          current = next;
        }
      }
      lines.add(_DiagramLine(current, style));
    }
  }

  final String label;
  final double width;
  final lines = <_DiagramLine>[];
  late Rect rect;
  double get contentWidth => math.max(1, width - 2 * DiagramLayout.inset);

  void place(double x, double y) {
    rect = Rect.fromLTWH(
      x,
      y,
      width,
      DiagramLayout.inset * 2 +
          lines.fold<double>(0, (height, line) => height + line.painter.height),
    );
  }
}

class RepositoryDiagramPainter extends CustomPainter {
  const RepositoryDiagramPainter._(this._layout, this._colors);
  final _RepositoryDiagramLayout _layout;
  final ChatColors _colors;

  @override
  void paint(Canvas canvas, Size size) {
    final root = _layout.root.rect;
    final edge = Paint()
      ..color = _colors.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    final arrow = Paint()..color = _colors.muted;
    const spine = DiagramLayout.inset + DiagramLayout.labelGap;
    if (_layout.vertical) {
      canvas.drawPath(
        Path()
          ..moveTo(root.left, root.center.dy)
          ..lineTo(spine, root.center.dy)
          ..lineTo(spine, _layout.children.last.rect.center.dy),
        edge,
      );
    }
    for (final (index, child) in _layout.children.indexed) {
      final target = child.rect;
      final label = _layout.labels[index];
      if (_layout.vertical) {
        final end = target.centerLeft;
        canvas.drawLine(Offset(spine, end.dy), end, edge);
        canvas.drawPath(
          Path()
            ..moveTo(end.dx, end.dy)
            ..lineTo(end.dx - 5, end.dy - 3)
            ..lineTo(end.dx - 5, end.dy + 3)
            ..close(),
          arrow,
        );
        label.paint(
          canvas,
          spine + DiagramLayout.labelGap,
          end.dy - label.painter.height - DiagramLayout.labelGap,
          end.dx - spine - DiagramLayout.labelGap * 2,
        );
      } else {
        final fraction = (index + 1) / (_layout.children.length + 1);
        final start = Offset(root.left + root.width * fraction, root.bottom);
        final end = target.topCenter;
        final shoulder = start.dy + DiagramLayout.rankGap / 3;
        final bend = end.dy - DiagramLayout.rankGap / 2;
        canvas.drawPath(
          Path()
            ..moveTo(start.dx, start.dy)
            ..cubicTo(start.dx, shoulder, end.dx, shoulder, end.dx, bend)
            ..lineTo(end.dx, end.dy),
          edge,
        );
        canvas.drawPath(
          Path()
            ..moveTo(end.dx, end.dy)
            ..lineTo(end.dx - 3, end.dy - 5)
            ..lineTo(end.dx + 3, end.dy - 5)
            ..close(),
          arrow,
        );
        label.paint(
          canvas,
          end.dx + DiagramLayout.labelGap,
          bend,
          target.width / 2 - DiagramLayout.labelGap,
        );
      }
    }
    for (final card in [_layout.root, ..._layout.children]) {
      final shape = RRect.fromRectAndRadius(
        card.rect,
        const Radius.circular(DiagramLayout.nodeRadius),
      );
      final isRoot = identical(card, _layout.root);
      canvas.drawRRect(
        shape,
        Paint()..color = isRoot ? _colors.selected : _colors.background,
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..color = isRoot ? _colors.button : _colors.line
          ..style = PaintingStyle.stroke,
      );
      var y = card.rect.top + DiagramLayout.inset;
      for (final line in card.lines) {
        final width = math.min(line.painter.width, card.contentWidth);
        line.paint(
          canvas,
          card.rect.center.dx - width / 2,
          y,
          card.contentWidth,
        );
        y += line.painter.height;
      }
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (_) => [
        for (final card in [_layout.root, ..._layout.children])
          CustomPainterSemantics(
            rect: card.rect,
            properties: SemanticsProperties(
              label: card.label,
              textDirection: TextDirection.ltr,
            ),
          ),
      ];

  @override
  bool shouldRepaint(RepositoryDiagramPainter oldDelegate) =>
      oldDelegate._layout != _layout || oldDelegate._colors != _colors;
}
