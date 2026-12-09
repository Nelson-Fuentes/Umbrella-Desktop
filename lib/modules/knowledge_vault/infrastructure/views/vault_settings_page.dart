import '../../../../shared/errors/user_message.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../../shared/widgets/surface_row.dart';
import '../../../../shared/widgets/markdown/markdown_preview.dart';
import '../../application/vault_feed_gateway.dart';
import '../../application/vault_rules_gateway.dart';
import 'commit_dialog.dart';
import 'feed_dialog.dart';

class VaultSettingsPage extends StatefulWidget {
  const VaultSettingsPage({
    super.key,
    required this.projectId,
    required this.gateway,
    required this.onClose,
    this.loadAgents,
    this.onOpenChat,
    this.onRules,
    this.onRemove,
    this.loadSessions,
    this.baseline,
    this.changesOnly = false,
  });

  final String projectId;
  final VaultFeedGateway gateway;
  final VoidCallback onClose;
  final Future<List<FeedAgent>> Function()? loadAgents;
  final OpenVaultFeedChat? onOpenChat;
  final Future<List<FeedSession>> Function()? loadSessions;
  final VoidCallback? onRules;
  final ValueChanged<bool>? onRemove;
  final Map<String, String>? baseline;
  final bool changesOnly;

  @override
  State<VaultSettingsPage> createState() => _VaultSettingsPageState();
}

enum _NoteTab { pending, approved, all }

typedef OpenVaultFeedChat =
    void Function(
      String session,
      String? prompt,
      Map<String, String>? baseline,
    );

class _VaultSettingsPageState extends State<VaultSettingsPage> {
  late final Timer _timer;
  final _selected = <String>{};
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  final _search = TextEditingController();
  List<VaultNote> _notes = [];
  VaultNoteWorkflow? _workflow;
  _NoteTab? _tab;
  VaultNote? _reading;
  Future<String?>? _preview;
  Future<void>? _poll;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  bool _showReader = false;

  VaultFeedGateway get gateway => widget.gateway;
  String get project => widget.projectId;

  @override
  void initState() {
    super.initState();
    _refreshPeriodically();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!_busy && TickerMode.valuesOf(context).enabled) {
        _refreshPeriodically();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _search.dispose();
    super.dispose();
  }

  void _refreshPeriodically() {
    unawaited(
      _poll ??= _refresh().whenComplete(() {
        _poll = null;
      }),
    );
  }

  Future<void> _refresh({List<String>? nextDrafts}) async {
    try {
      final listing = await gateway.listNotes(project);
      if (!mounted) return;
      setState(() {
        _workflow = listing.workflow;
        _notes =
            listing.notes
                .where((note) => widget.baseline?[note.path] != note.revision)
                .toList()
              ..sort((a, b) {
                final folder = _folderOf(a.path).compareTo(_folderOf(b.path));
                return folder == 0 ? a.path.compareTo(b.path) : folder;
              });
        _error = null;
        final draftPaths = _notes.where(_isDraft).map((note) => note.path);
        _tab ??= draftPaths.isEmpty ? _NoteTab.all : _NoteTab.pending;
        _selected.retainAll(draftPaths);

        String? path = _reading?.path;
        if (nextDrafts != null) {
          path = nextDrafts.where(draftPaths.contains).firstOrNull;
        }
        final note = _notes.where((note) => note.path == path).firstOrNull;
        _setReading(note);
        if (note == null) _showReader = false;
      });
    } catch (error) {
      if (mounted) setState(() => _error = userMessage(error));
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  void _setReading(VaultNote? note) {
    if (note?.path != _reading?.path || note?.revision != _reading?.revision) {
      _preview = note == null ? null : _readPreview(note.path);
    }
    _reading = note;
  }

  Future<String?> _readPreview(String path) async {
    try {
      return await gateway.readNote(project, path);
    } catch (_) {
      return null;
    }
  }

  bool _isDraft(VaultNote note) => note.status == VaultNoteStatus.draft;

  String _folderOf(String path) {
    final last = path.lastIndexOf(RegExp(r'[/\\]'));
    return last < 0 ? '' : path.substring(0, last);
  }

  String _capitalize(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

  String _folderLabel(String folder) {
    if (folder.isEmpty) return 'Raíz';
    return folder
        .split(RegExp(r'[/\\]'))
        .map((part) {
          final name = part
              .replaceFirst(RegExp(r'^\d+[-_\s]+'), '')
              .replaceAll(RegExp(r'[-_]+'), ' ');
          return _capitalize(name.isEmpty ? part : name);
        })
        .join(' / ');
  }

  String get _pendingLabel => switch (_workflow?.pending) {
    null || 'draft' => 'Borrador',
    final String value => _capitalize(value),
  };

  String get _approvedLabel => switch (_workflow?.approved) {
    null || 'approved' || 'aprobado' => 'Aprobada',
    final String value => _capitalize(value),
  };

  List<VaultNote> get _visible {
    final query = _search.text.trim().toLowerCase();
    return _notes.where((note) {
      final inTab = switch (_tab) {
        _NoteTab.pending => _isDraft(note),
        _NoteTab.approved => note.status == VaultNoteStatus.approved,
        _ => true,
      };
      return inTab &&
          (note.title.toLowerCase().contains(query) ||
              note.path.toLowerCase().contains(query));
    }).toList();
  }

  Future<void> _feed() async {
    try {
      final chat = await showDialog<RulesChat>(
        context: context,
        builder: (_) => FeedDialog(
          projectId: project,
          gateway: gateway,
          loadAgents: widget.loadAgents!,
        ),
      );
      if (!mounted || chat == null) return;
      final baseline = {
        for (final note in (await gateway.listNotes(project)).notes)
          note.path: note.revision,
      };
      if (mounted) {
        widget.onOpenChat?.call(chat.sessionId, chat.prompt, baseline);
      }
    } catch (error) {
      if (mounted) _notice(userMessage(error));
    }
  }

  Future<void> _resume() async {
    try {
      final sessions = await widget.loadSessions!();
      if (!mounted) return;
      final session = await showDialog<String>(
        context: context,
        builder: (context) => DialogFrame(
          title: 'Retomar alimentación',
          content: sessions.isEmpty
              ? const Text('No hay sesiones de alimentación guardadas.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final session in sessions)
                      SurfaceRow(
                        onTap: () => Navigator.pop(context, session.id),
                        child: Text(session.title),
                      ),
                  ],
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      );
      if (mounted && session != null) {
        widget.onOpenChat?.call(session, null, null);
      }
    } catch (error) {
      if (mounted) _notice(userMessage(error));
    }
  }

  Future<void> _approve(List<VaultNote> notes, {bool advance = false}) async {
    if (_busy) return;
    final currentPath = _reading?.path;
    final visibleDrafts = _visible
        .where(_isDraft)
        .map((note) => note.path)
        .toList();
    final currentIndex = visibleDrafts.indexOf(currentPath ?? '');
    final nextDrafts = [
      ...visibleDrafts.skip(currentIndex + 1),
      ...visibleDrafts.take(currentIndex < 0 ? 0 : currentIndex),
    ];
    final reviewed = notes.where((note) => note.reviewed).length;
    // Se confirma antes de _mutate: el indicador de progreso no debe animarse
    // mientras se espera la respuesta del usuario.
    if (reviewed > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => DialogFrame(
          title: 'Aprobar ${notes.length} notas',
          content: Notice(
            title:
                'Confirmas el cambio de estado de $reviewed notas marcadas como revisadas.',
            tone: StatusTone.warning,
            compact: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Aprobar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    await _mutate(
      () => gateway.approveNotes(
        project,
        notes.map((note) => note.path).toList(),
        confirmReviewed: reviewed > 0,
      ),
      approving: true,
      nextDrafts: advance ? nextDrafts : null,
    );
  }

  Future<void> _undo() => _mutate(() => gateway.undoApproval(project));

  Future<void> _mutate(
    Future<VaultNoteResult?> Function() action, {
    bool approving = false,
    List<String>? nextDrafts,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _poll;
      if (!mounted) return;
      final result = await action();
      if (!mounted || result == null) return;
      final skipped = result.skipped.isEmpty
          ? ''
          : '\nSin cambiar (${result.skipped.length}): ${result.skipped.join(', ')}';
      final label = switch ((approving, result.count)) {
        (true, 0) => 'No se aprobaron notas',
        (true, 1) => 'Nota aprobada',
        (true, final count) => '$count notas aprobadas',
        (false, 1) => 'Nota restaurada',
        (false, final count) => '$count notas restauradas',
      };
      await _refresh(nextDrafts: result.count > 0 ? nextDrafts : null);
      if (!mounted) return;
      _notice('$label$skipped', canUndo: approving && result.count > 0);
    } catch (error) {
      if (mounted) _notice(userMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message, {bool canUndo = false}) {
    _messenger.currentState
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: canUndo
              ? SnackBarAction(label: 'Deshacer', onPressed: _undo)
              : null,
        ),
      );
  }

  List<Widget> _headerActions(bool compact, ChatColors colors) => [
    if (widget.onRules != null)
      if (compact)
        IconAction(
          label: 'Reglas',
          icon: Icons.tune,
          onPressed: _busy ? null : widget.onRules,
        )
      else
        OutlinedButton(
          onPressed: _busy ? null : widget.onRules,
          child: const Text('Reglas'),
        ),
    if (widget.loadSessions != null)
      if (compact)
        IconAction(
          label: 'Retomar',
          icon: Icons.history,
          onPressed: _busy ? null : _resume,
        )
      else
        OutlinedButton(
          onPressed: _busy ? null : _resume,
          child: const Text('Retomar'),
        ),
    if (widget.loadAgents != null)
      if (compact)
        IconAction(
          label: 'Alimentar',
          icon: Icons.add,
          filled: true,
          onPressed: _busy ? null : _feed,
        )
      else
        FilledButton(
          onPressed: _busy ? null : _feed,
          child: const Text('Alimentar'),
        ),
    if (widget.onRemove != null)
      PopupMenuButton<bool>(
        tooltip: 'Más opciones',
        enabled: !_busy,
        onSelected: widget.onRemove,
        icon: const Icon(Icons.more_vert, size: 18),
        style: IconButton.styleFrom(
          minimumSize: Size.zero,
          fixedSize: const Size.square(IconAction.extent),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: colors.ink,
          shape: const RoundedRectangleBorder(
            borderRadius: WorkspaceLayout.actionRadius,
          ),
          side: BorderSide(color: colors.line),
        ),
        itemBuilder: (_) => [
          const PopupMenuItem(value: true, child: Text('Cambiar Vault')),
          PopupMenuItem(
            value: false,
            child: Text(
              'Quitar el Vault',
              style: TextStyle(color: colors.danger),
            ),
          ),
        ],
      ),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < 800;
      final compact = constraints.maxWidth < 540;
      final readingOnly = narrow && _showReader;
      final colors = context.palette;
      final workflowSubtitle = _workflow == null
          ? null
          : '${_workflow!.source == null ? 'Valores predeterminados' : 'Estados según ${_workflow!.source}'}: '
                '${_workflow!.pending} → ${_workflow!.approved}';
      return ScaffoldMessenger(
        key: _messenger,
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: widget.changesOnly
                    ? 'Cambios del Vault'
                    : 'Notas del Vault',
                subtitle: workflowSubtitle,
                compact: compact,
                leading: [
                  IconAction(
                    label: readingOnly ? 'Volver a la lista' : 'Volver',
                    icon: Icons.arrow_back,
                    onPressed: readingOnly
                        ? () => setState(() => _showReader = false)
                        : widget.onClose,
                  ),
                ],
                actions: _headerActions(compact, colors),
              ),
              if (_loading || _busy)
                const LinearProgressIndicator(
                  minHeight: WorkspaceLayout.progressHeight,
                ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Notice(title: error, tone: StatusTone.error),
                ),
              Expanded(
                child: narrow
                    ? readingOnly
                          ? _reader(colors)
                          : _list(colors, fullWidth: true)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: (constraints.maxWidth * .36)
                                .clamp(320.0, 420.0)
                                .toDouble(),
                            child: _list(colors),
                          ),
                          Expanded(child: _reader(colors)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _list(ChatColors colors, {bool fullWidth = false}) {
    final visible = _visible;
    final drafts = visible.where(_isDraft).toList();
    final selection = drafts
        .where((note) => _selected.contains(note.path))
        .toList();
    final allSelected = drafts.isNotEmpty && selection.length == drafts.length;
    final grouped = <String, List<VaultNote>>{};
    for (final note in visible) {
      (grouped[_folderOf(note.path)] ??= []).add(note);
    }
    final pending = _notes.where(_isDraft).length;
    final approved = _notes
        .where((note) => note.status == VaultNoteStatus.approved)
        .length;
    final labels = [
      (_NoteTab.pending, 'Pendientes · $pending'),
      (_NoteTab.approved, 'Aprobadas · $approved'),
      (_NoteTab.all, 'Todas · ${_notes.length}'),
    ];
    final activeTab = _tab ?? _NoteTab.all;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: fullWidth
            ? null
            : Border(right: BorderSide(color: colors.line)),
      ),
      child: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              key: const PageStorageKey('vault-note-list'),
              primary: false,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(12),
                  sliver: SliverList.list(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: colors.soft,
                          borderRadius: WorkspaceLayout.actionRadius,
                        ),
                        child: Row(
                          spacing: 2,
                          children: [
                            for (final (tab, label) in labels)
                              Expanded(
                                child: InkWell(
                                  borderRadius: WorkspaceLayout.actionRadius,
                                  onTap: () => setState(() => _tab = tab),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 36,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: activeTab == tab
                                          ? colors.card
                                          : Colors.transparent,
                                      borderRadius:
                                          WorkspaceLayout.actionRadius,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: BrandTypography.chip.copyWith(
                                        color: activeTab == tab
                                            ? colors.ink
                                            : colors.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Buscar por título',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      if (drafts.isNotEmpty || _workflow != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              if (drafts.isNotEmpty)
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => setState(() {
                                          final paths = drafts.map(
                                            (note) => note.path,
                                          );
                                          if (allSelected) {
                                            _selected.removeAll(paths);
                                          } else {
                                            _selected.addAll(paths);
                                          }
                                        }),
                                  child: Text(
                                    allSelected
                                        ? 'Quitar selección'
                                        : 'Seleccionar todas',
                                  ),
                                ),
                              const Spacer(),
                              if (_workflow != null)
                                IconAction(
                                  label: 'Deshacer última aprobación',
                                  icon: Icons.undo,
                                  compact: true,
                                  borderless: true,
                                  onPressed: _busy ? null : _undo,
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (_loading && _notes.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: WorkspaceLayout.cardPadding,
                        child: StateCard.loading(
                          title: 'Notas del Vault',
                          compact: true,
                        ),
                      ),
                    ),
                  )
                else ...[
                  for (final entry in grouped.entries) ...[
                    SliverToBoxAdapter(
                      key: ValueKey((entry.key, 'header')),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Text(
                          _folderLabel(entry.key),
                          style: ChatTypography.section.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ),
                    ),
                    SliverList.builder(
                      key: ValueKey(entry.key),
                      itemCount: entry.value.length,
                      itemBuilder: (_, index) =>
                          _row(entry.value[index], colors),
                    ),
                  ],
                  if (visible.isEmpty && !_loading)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _empty(pending),
                    ),
                ],
              ],
            ),
          ),
          if (drafts.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.line)),
              ),
              child: Row(
                spacing: WorkspaceLayout.controlGap,
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy || selection.isEmpty
                          ? null
                          : () => _approve(selection),
                      icon: const Icon(Icons.done, size: 18),
                      label: Text('Aprobar ${selection.length}'),
                    ),
                  ),
                  IconAction(
                    label: 'Aprobar todas las pendientes',
                    icon: Icons.done_all,
                    onPressed: _busy ? null : () => _approve(drafts),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _empty(int pending) {
    final (title, detail) = switch ((
      _search.text.trim().isNotEmpty,
      widget.changesOnly,
      pending,
    )) {
      (true, _, _) => ('Sin resultados', null),
      (false, true, _) => ('Sin notas nuevas o modificadas.', null),
      (false, false, 0) => (
        'Todo revisado',
        'No quedan borradores. Usa Alimentar para crear notas nuevas.',
      ),
      _ => ('No hay notas en esta pestaña.', null),
    };
    return Center(
      child: Padding(
        padding: WorkspaceLayout.cardPadding,
        child: StateCard.empty(
          title: title,
          message: detail,
          compact: true,
          actions: [
            if (!widget.changesOnly &&
                pending == 0 &&
                _search.text.trim().isEmpty &&
                widget.loadAgents != null)
              FilledButton(
                onPressed: _busy ? null : _feed,
                child: const Text('Alimentar'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(VaultNote note, ChatColors colors) {
    final selected = note.path == _reading?.path;
    final statusChip = switch (note.status) {
      VaultNoteStatus.draft => StatusChip(
        label: _pendingLabel,
        tone: StatusTone.warning,
      ),
      VaultNoteStatus.approved => StatusChip(
        label: _approvedLabel,
        tone: StatusTone.success,
        icon: Icons.check,
      ),
      null => const StatusChip(label: 'Sin estado', tone: StatusTone.neutral),
    };
    return DecoratedBox(
      key: ValueKey(note.path),
      decoration: BoxDecoration(
        color: selected ? colors.selected : Colors.transparent,
      ),
      child: SurfaceRow(
        onTap: () => setState(() {
          _setReading(note);
          _showReader = true;
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: WorkspaceLayout.controlGap,
            children: [
              if (_isDraft(note))
                Checkbox(
                  semanticLabel: 'Seleccionar ${note.title}',
                  value: _selected.contains(note.path),
                  onChanged: _busy
                      ? null
                      : (checked) => setState(() {
                          if (checked == true) {
                            _selected.add(note.path);
                          } else {
                            _selected.remove(note.path);
                          }
                        }),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ChatTypography.emphasized.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    if (note.reviewed)
                      Text(
                        'Revisada',
                        style: BrandTypography.caption.copyWith(
                          color: colors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              statusChip,
            ],
          ),
        ),
      ),
    );
  }

  Widget _reader(ChatColors colors) {
    final note = _reading;
    if (note == null) {
      return const Padding(
        padding: WorkspaceLayout.pagePadding,
        child: Center(
          child: StateCard.empty(
            title: 'Selecciona una nota para leerla.',
            compact: true,
          ),
        ),
      );
    }
    final (statusLabel, tone) = switch (note.status) {
      VaultNoteStatus.draft => (
        '$_pendingLabel, pendiente de tu revisión',
        StatusTone.warning,
      ),
      VaultNoteStatus.approved => (_approvedLabel, StatusTone.success),
      null => ('Sin estado', StatusTone.neutral),
    };
    return Padding(
      padding: WorkspaceLayout.pagePadding,
      child: SurfaceCard(
        padding: EdgeInsets.zero,
        child: CustomScrollView(
          key: PageStorageKey('vault-preview-${note.path}'),
          primary: false,
          slivers: [
            SliverPadding(
              padding: WorkspaceLayout.cardPadding,
              sliver: SliverList.list(
                children: [
                  Wrap(
                    spacing: WorkspaceLayout.controlGap,
                    runSpacing: WorkspaceLayout.controlGap,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        note.path,
                        style: BrandTypography.sectionTitle.copyWith(
                          color: colors.ink,
                        ),
                      ),
                      Wrap(
                        spacing: WorkspaceLayout.controlGap,
                        runSpacing: WorkspaceLayout.controlGap,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: statusLabel, tone: tone),
                          if (_isDraft(note))
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _approve([note], advance: true),
                              icon: const Icon(Icons.done, size: 18),
                              label: const Text('Aprobar y ver siguiente'),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: FutureBuilder<String?>(
                        future: _preview,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState !=
                              ConnectionState.done) {
                            return const StateCard.loading(
                              title: 'Cargando nota…',
                              compact: true,
                            );
                          }
                          final text = snapshot.data;
                          if (text == null) {
                            return const Notice(
                              title: 'No se pudo leer la nota.',
                              tone: StatusTone.error,
                            );
                          }
                          return MarkdownPreview(
                            text: text,
                            path: note.path,
                            colors: colors,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VaultFeedChatActions extends StatelessWidget {
  const VaultFeedChatActions({
    super.key,
    required this.projectId,
    required this.gateway,
    required this.running,
    this.baseline,
    this.loadAgents,
    this.loadSessions,
    this.onOpenChat,
    this.onRules,
  });

  final String projectId;
  final VaultFeedGateway gateway;
  final bool running;
  final Map<String, String>? baseline;
  final Future<List<FeedAgent>> Function()? loadAgents;
  final Future<List<FeedSession>> Function()? loadSessions;
  final OpenVaultFeedChat? onOpenChat;
  final VoidCallback? onRules;

  Future<void> _commit(BuildContext context) async {
    try {
      final submodule = await gateway.isSubmodule(projectId);
      if (!context.mounted) return;
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => CommitDialog(
          projectId: projectId,
          gateway: gateway,
          isSubmodule: submodule,
        ),
      );
      if (context.mounted && saved == true) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Vault guardado en Git.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(userMessage(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('Chat de alimentación'),
        TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => Dialog(
              child: SizedBox(
                width: 960,
                height: 650,
                child: VaultSettingsPage(
                  projectId: projectId,
                  gateway: gateway,
                  changesOnly: true,
                  baseline: baseline,
                  onClose: () => Navigator.pop(context),
                  loadAgents: loadAgents,
                  loadSessions: loadSessions,
                  onRules: onRules == null
                      ? null
                      : () {
                          Navigator.pop(context);
                          onRules!();
                        },
                  onOpenChat: onOpenChat == null
                      ? null
                      : (session, prompt, baseline) {
                          Navigator.pop(context);
                          onOpenChat!(session, prompt, baseline);
                        },
                ),
              ),
            ),
          ),
          child: Text(baseline == null ? 'Notas del Vault' : 'Cambios'),
        ),
        TextButton(
          onPressed: running ? null : () => _commit(context),
          child: const Text('Finalizar y guardar en Git'),
        ),
      ],
    ),
  );
}
