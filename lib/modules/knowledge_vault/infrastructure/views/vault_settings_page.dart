import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../agent_chat/agent_chat.dart';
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

enum _VaultAction { rules, resume, replace, remove }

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
      if (mounted) setState(() => _error = error.toString());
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
      if (mounted) _notice(error.toString());
    }
  }

  Future<void> _resume() async {
    try {
      final sessions = await widget.loadSessions!();
      if (!mounted) return;
      final session = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Retomar alimentación'),
          children: [
            if (sessions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No hay sesiones de alimentación guardadas.'),
              ),
            for (final session in sessions)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, session.id),
                child: Text(session.title),
              ),
          ],
        ),
      );
      if (mounted && session != null) {
        widget.onOpenChat?.call(session, null, null);
      }
    } catch (error) {
      if (mounted) _notice(error.toString());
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
        builder: (context) => AlertDialog(
          title: Text('Aprobar ${notes.length} notas'),
          content: Text(
            'Confirmas el cambio de estado de $reviewed notas marcadas como revisadas.',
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
      if (mounted) _notice(error.toString());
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

  void _runAction(_VaultAction action) {
    switch (action) {
      case _VaultAction.rules:
        widget.onRules?.call();
      case _VaultAction.resume:
        unawaited(_resume());
      case _VaultAction.replace:
        widget.onRemove?.call(true);
      case _VaultAction.remove:
        widget.onRemove?.call(false);
    }
  }

  List<Widget> _headerActions(bool compact) {
    final menu = <PopupMenuEntry<_VaultAction>>[
      if (compact && widget.onRules != null)
        const PopupMenuItem(value: _VaultAction.rules, child: Text('Reglas')),
      if (compact && widget.loadSessions != null)
        const PopupMenuItem(value: _VaultAction.resume, child: Text('Retomar')),
      if (widget.onRemove != null) ...[
        const PopupMenuItem(
          value: _VaultAction.replace,
          child: Text('Cambiar Vault'),
        ),
        const PopupMenuItem(
          value: _VaultAction.remove,
          child: Text('Quitar el Vault'),
        ),
      ],
    ];
    return [
      if (!compact && widget.onRules != null)
        TextButton(onPressed: widget.onRules, child: const Text('Reglas')),
      if (!compact && widget.loadSessions != null)
        TextButton(onPressed: _resume, child: const Text('Retomar')),
      if (widget.loadAgents != null)
        if (compact)
          IconButton.filled(
            onPressed: _feed,
            tooltip: 'Alimentar',
            icon: const Icon(Icons.add),
          )
        else
          FilledButton(onPressed: _feed, child: const Text('Alimentar')),
      if (menu.isNotEmpty)
        PopupMenuButton<_VaultAction>(
          tooltip: 'Más opciones',
          enabled: !_busy,
          onSelected: _runAction,
          itemBuilder: (_) => menu,
        ),
      const SizedBox(width: 8),
    ];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < 800;
      final readingOnly = narrow && _showReader;
      final colors = context.palette;
      return ScaffoldMessenger(
        key: _messenger,
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: IconButton(
              onPressed: readingOnly
                  ? () => setState(() => _showReader = false)
                  : widget.onClose,
              icon: const Icon(Icons.arrow_back),
              tooltip: readingOnly ? 'Volver a la lista' : 'Volver',
            ),
            title: Text(
              widget.changesOnly ? 'Cambios del Vault' : 'Notas del Vault',
              overflow: TextOverflow.ellipsis,
            ),
            actions: _headerActions(constraints.maxWidth < 540),
          ),
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (_loading || _busy) const LinearProgressIndicator(),
                if (_error case final error?) Text(error, maxLines: 2),
                Expanded(
                  child: narrow
                      ? readingOnly
                            ? _reader(colors)
                            : _list(colors)
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: (constraints.maxWidth * .38)
                                  .clamp(360.0, 460.0)
                                  .toDouble(),
                              child: _list(colors),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _reader(colors)),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _card(ChatColors colors, Widget content) => Material(
    color: colors.card,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: WorkspaceLayout.paneRadius,
      side: BorderSide(color: colors.line),
    ),
    child: content,
  );

  Widget _list(ChatColors colors) {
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

    return _card(
      colors,
      Column(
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
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SegmentedButton<_NoteTab>(
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          segments: [
                            for (final (tab, label) in labels)
                              ButtonSegment(value: tab, label: Text(label)),
                          ],
                          selected: {_tab ?? _NoteTab.all},
                          onSelectionChanged: (tabs) =>
                              setState(() => _tab = tabs.single),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Buscar por título',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                      ),
                      if (drafts.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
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
                            if (selection.isNotEmpty)
                              FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () => _approve(selection),
                                child: Text('Aprobar ${selection.length}'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                for (final entry in grouped.entries) ...[
                  SliverToBoxAdapter(
                    key: ValueKey((entry.key, 'header')),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        _folderLabel(entry.key),
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: colors.muted),
                      ),
                    ),
                  ),
                  SliverList.builder(
                    key: ValueKey(entry.key),
                    itemCount: entry.value.length,
                    itemBuilder: (_, index) => _row(entry.value[index], colors),
                  ),
                ],
                if (visible.isEmpty && !_loading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _empty(pending),
                  ),
              ],
            ),
          ),
          if (_workflow case final workflow?)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 4, bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${workflow.source == null ? 'Valores predeterminados' : 'Estados según ${workflow.source}'}: '
                      '${workflow.pending} → ${workflow.approved}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: colors.muted),
                    ),
                  ),
                  IconButton(
                    onPressed: _busy ? null : _undo,
                    tooltip: 'Deshacer última aprobación',
                    icon: const Icon(Icons.undo),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (detail != null) Text(detail, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _row(VaultNote note, ChatColors colors) {
    final state = switch (note.status) {
      VaultNoteStatus.draft => _pendingLabel,
      VaultNoteStatus.approved => null,
      null => 'Sin estado',
    };
    return ListTile(
      key: ValueKey(note.path),
      selected: note.path == _reading?.path,
      selectedTileColor: colors.selected,
      onTap: () => setState(() {
        _setReading(note);
        _showReader = true;
      }),
      leading: _isDraft(note)
          ? Checkbox(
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
            )
          : null,
      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: state == null && !note.reviewed
          ? null
          : Text([?state, if (note.reviewed) 'Revisada'].join(' · ')),
      trailing: note.status == VaultNoteStatus.approved
          ? Tooltip(message: _approvedLabel, child: const Icon(Icons.check))
          : null,
    );
  }

  Widget _reader(ChatColors colors) {
    final note = _reading;
    if (note == null) {
      return _card(
        colors,
        const Center(child: Text('Selecciona una nota para leerla.')),
      );
    }
    final status = switch (note.status) {
      VaultNoteStatus.draft => '$_pendingLabel, pendiente de tu revisión',
      VaultNoteStatus.approved => _approvedLabel,
      null => 'Sin estado',
    };
    return _card(
      colors,
      CustomScrollView(
        key: PageStorageKey('vault-preview-${note.path}'),
        primary: false,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                Text(note.path, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(status, style: TextStyle(color: colors.muted)),
                    if (_isDraft(note))
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _approve([note], advance: true),
                        child: const Text('Aprobar y ver siguiente'),
                      ),
                  ],
                ),
                const Divider(),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: FutureBuilder<String?>(
                      future: _preview,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const CircularProgressIndicator();
                        }
                        final text = snapshot.data;
                        if (text == null) {
                          return const Text('No se pudo leer la nota.');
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
        ).showSnackBar(SnackBar(content: Text(error.toString())));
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
