import 'dart:async';
import 'package:file_picker/file_picker.dart';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/sidebar_navigation.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../../shared/widgets/surface_row.dart';
import '../../../../shared/session_note_approval.dart';
import '../../../../shared/system_notifier.dart';
import '../../../../app/theme/typography.dart';
import '../../application/chat_controller.dart';
import '../../application/changes_controller.dart';
import 'changes_tab.dart';
import 'widgets/agent_action.dart';
import '../../../../shared/widgets/markdown/chat_markdown.dart';
import 'widgets/chat_search_dialog.dart';
import 'widgets/composer.dart';
import 'widgets/model_selector.dart';
import 'widgets/skill_menu.dart';
import 'widgets/usage_panel.dart';

SidebarSession sidebarSession(
  ChatSessionSummary session, {
  bool unread = false,
}) => (
  id: session.id,
  title: session.title,
  updatedAt: session.updatedAt,
  running: session.running,
  unread: unread,
);

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.gateway,
    required this.onConfiguration,
    this.onSidebarConnection,
    this.sidebarVisible = false,
    this.onToggleTheme,
    this.localDateTime,
    this.chooseAttachments,
    this.buildTerminal,
    this.onOverview,
    this.onBack,
    this.onProjects,
    this.initialSession,
    this.initialDraft,
    this.sendInitialDraft = false,
    this.buildSessionActions,
    this.startNewSession = false,
    this.noteApproval,
    this.notifier,
  });

  final ChatGateway gateway;
  final SessionNoteApproval? noteApproval;
  final SystemNotifier? notifier;
  final VoidCallback onConfiguration;
  final VoidCallback? onOverview;
  final VoidCallback? onBack;
  final VoidCallback? onProjects;
  final String? initialSession;
  final String? initialDraft;
  final bool sendInitialDraft;
  final Widget Function(String? sessionId, bool running)? buildSessionActions;
  final bool startNewSession;
  final void Function(ChatScreenState, bool connected)? onSidebarConnection;
  final bool sidebarVisible;
  final VoidCallback? onToggleTheme;
  final DateTime Function(int seconds)? localDateTime;
  final Future<List<String>> Function()? chooseAttachments;
  final Widget Function(
    ValueNotifier<String?> commands,
    ValueChanged<String> onAttachOutput,
  )?
  buildTerminal;

  @override
  ChatScreenState createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  late final SystemNotifier _notifier =
      widget.notifier ?? LocalSystemNotifier();
  void _notificationSelected(String? sessionId) {
    if (mounted && sessionId != null) {
      sidebarHistory.onOpen(sessionId);
    }
  }

  late final _changes = switch (widget.gateway) {
    final SessionChangesGateway gateway => ChangesController(
      gateway,
      widget.noteApproval,
    ),
    _ => null,
  };
  late final _chat = ChatController(
    widget.gateway,
    onChangesUpdated: (session) => _changes?.changed(session),
    onBackgroundResponse: _notifyBackgroundResponse,
    onResponseFinished: _notifyResponseFinished,
  );
  final _draft = TextEditingController();
  late String? _initialDraft = widget.initialDraft;
  late bool _autoSend = widget.sendInitialDraft;
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _files = <String>[];
  final _visibleDiff = GlobalKey();
  final _terminalCommand = ValueNotifier<String?>(null);
  bool _showTerminal = false;
  bool _sessionChangesVisible = false;
  bool _terminalOpened = false;
  String? _expandedAction;
  bool? _darkOverride;

  bool get _dark =>
      _darkOverride ?? Theme.of(context).brightness == Brightness.dark;
  bool _showEnvironment = true;
  double? _panelWidth;
  int _acceptedPrompts = 0;
  String? _visibleRoom;
  final _selectorAnchor = GlobalKey();

  Listenable get sidebarChanges => _chat;

  final _pendingBackgroundNotices = <String, Object>{};
  Object? _visibleBackgroundNotice;

  String _responseNotificationMessage(String sessionId) {
    final title = _chat.sessions
        .where((session) => session.id == sessionId)
        .firstOrNull
        ?.title;
    return title == null ? 'Una conversación respondió' : 'Respondió: $title';
  }

  void _notifyResponseFinished(String sessionId, {required bool visible}) {
    if (!mounted || !visible) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      unawaited(
        _notifier.show(
          title: 'Umbrella',
          body: _responseNotificationMessage(sessionId),
          payload: sessionId,
        ),
      );
    }
  }

  void _notifyBackgroundResponse(String sessionId) {
    if (!mounted) return;
    final message = _responseNotificationMessage(sessionId);
    final messenger = ScaffoldMessenger.of(context);
    final pending = _pendingBackgroundNotices[sessionId];
    if (pending != null) {
      if (!identical(pending, _visibleBackgroundNotice)) return;
      messenger.hideCurrentSnackBar();
      _visibleBackgroundNotice = null;
    }
    final notice = Object();
    _pendingBackgroundNotices[sessionId] = notice;
    final snackbar = Notice.show(
      context,
      onVisible: () => _visibleBackgroundNotice = notice,
      title: message,
      tone: StatusTone.success,
      actions: [
        IconAction(
          label: 'Abrir',
          icon: Icons.open_in_new,
          onPressed: () {
            messenger.hideCurrentSnackBar();
            if (mounted) sidebarHistory.onOpen(sessionId);
          },
        ),
      ],
    );
    unawaited(
      snackbar.closed.then((_) {
        if (identical(_pendingBackgroundNotices[sessionId], notice)) {
          _pendingBackgroundNotices.remove(sessionId);
        }
        if (identical(_visibleBackgroundNotice, notice)) {
          _visibleBackgroundNotice = null;
        }
      }),
    );
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      unawaited(
        _notifier.show(title: 'Umbrella', body: message, payload: sessionId),
      );
    }
  }

  SidebarHistory get sidebarHistory => SidebarHistory(
    sessions: _managed
        ? _chat.sessions
              .map(
                (session) => sidebarSession(
                  session,
                  unread: _chat.hasUnread(session.id),
                ),
              )
              .toList()
        : [
            (
              id: '',
              title: _title,
              updatedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
              running: false,
              unread: false,
            ),
          ],
    selected: _managed ? _chat.sessionId : '',
    onOpen: _managed ? _chat.open : (_) {},
    onRename: _managed ? _chat.rename : null,
    onDelete: _managed ? _chat.delete : null,
  );

  VoidCallback? get newSessionAction =>
      _chat.loading || (!_managed && _chat.running) ? null : _newSession;

  VoidCallback? get searchAction => _managed ? _showSearch : null;

  Future<void> leaveChat(VoidCallback navigate) async {
    if (_chat.hasPendingResponses) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => DialogFrame(
          title: 'Hay respuestas en curso',
          content: const Text(
            'Al salir dejarás de ver los fragmentos en directo. '
            'Puedes volver a la sesión para consultar la respuesta guardada.',
          ),
          actions: [
            IconAction(
              label: 'Seguir en el chat',
              icon: Icons.chat_bubble_outline,
              foreground: _colors.ink,
              onPressed: () => Navigator.pop(context, false),
            ),
            IconAction(
              label: 'Salir del chat',
              icon: Icons.logout,
              filled: true,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    if (mounted) navigate();
  }

  final _skillMenu = GlobalKey<SkillMenuState>();

  bool get _composing =>
      _draft.value.isComposingRangeValid && !_draft.value.composing.isCollapsed;

  bool get _canStop => _chat.running && !_chat.awaitingStart && !_chat.stopping;

  void _sendDraft() {
    if (_composing || !_chat.canSend || _draft.text.trim().isEmpty) return;
    _chat.send(_draft.text, attachments: List.of(_files));
  }

  KeyEventResult _onComposerKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (_composing ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      if (keyboard.isShiftPressed) {
        if (!_chat.awaitingStart) {
          final value = _draft.value;
          final selection = value.selection;
          final start = selection.isValid ? selection.start : value.text.length;
          final end = selection.isValid ? selection.end : start;
          _draft.value = TextEditingValue(
            text: value.text.replaceRange(start, end, '\n'),
            selection: TextSelection.collapsed(offset: start + 1),
          );
        }
      } else if (_skillMenu.currentState?.selectFirst(_draft.text) != true) {
        _sendDraft();
      }
    }
    return KeyEventResult.handled;
  }

  ChatColors get _colors => _dark ? ChatColors.dark : ChatColors.light;

  @override
  void initState() {
    super.initState();
    _notifier.setOnSelected(_notificationSelected);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSidebarConnection?.call(this, true);
    });
    _chat.addListener(_conversationChanged);
    unawaited(
      _chat.prepare(
        newSession: widget.startNewSession,
        initialSession: widget.initialSession,
      ),
    );
  }

  @override
  void dispose() {
    final disconnect = widget.onSidebarConnection;
    if (disconnect != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => disconnect(this, false),
      );
    }
    _chat.removeListener(_conversationChanged);
    _notifier.clearOnSelected(_notificationSelected);
    _chat.dispose();
    _changes?.dispose();
    _draft.dispose();
    _focus.dispose();
    _scroll.dispose();
    _terminalCommand.dispose();
    super.dispose();
  }

  void _openTerminal([String? command]) {
    if (widget.buildTerminal == null) return;
    setState(() {
      _showEnvironment = true;
      _showTerminal = true;
      _sessionChangesVisible = false;
      _terminalOpened = true;
    });
    if (command != null) _terminalCommand.value = command;
  }

  void _attachTerminalOutput(String output) {
    final draft = _draft.text;
    final text =
        '${draft.isEmpty ? '' : '$draft\n\n'}Salida de la terminal:\n```\n$output\n```';
    _draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focus.requestFocus();
  }

  void _conversationChanged() {
    _changes?.scope(_chat.room?.projectId, _chat.sessionId);
    final count = _chat.exchanges.length;
    final switched = _visibleRoom != _chat.sessionId;
    _visibleRoom = _chat.sessionId;
    final accepted = count > _acceptedPrompts;
    if (switched &&
        _visibleRoom == widget.initialSession &&
        _initialDraft != null) {
      _draft.text = _initialDraft!;
      _initialDraft = null;
    } else if (switched ||
        (accepted && _draft.text == _chat.exchanges.last.prompt)) {
      _draft.clear();
    }
    if (_autoSend &&
        _visibleRoom == widget.initialSession &&
        _initialDraft == null &&
        _chat.canSend) {
      _autoSend = false;
      // Una sesión con historial ya recibió el mensaje.
      if (count == 0) {
        scheduleMicrotask(() {
          if (mounted) _sendDraft();
        });
      }
    }
    if (switched || accepted) _files.clear();
    if (switched) _expandedAction = null;
    _acceptedPrompts = count;
    final atBottom = !_scroll.hasClients || _scroll.position.extentAfter < 80;
    if (switched || accepted || atBottom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  Future<void> _pickAttachments() async {
    final room = _chat.sessionId;
    final choose = widget.chooseAttachments;
    final paths = choose == null
        ? (await FilePicker.platform.pickFiles(
                allowMultiple: true,
              ))?.files.map((file) => file.path).nonNulls.toList() ??
              const <String>[]
        : await choose();
    if (!mounted || room != _chat.sessionId) return;
    setState(
      () => _files.addAll(paths.where((path) => !_files.contains(path))),
    );
  }

  Future<void> _newSession() async {
    if (_chat.loading || (_chat.managed == null && _chat.running)) return;
    await _chat.prepare(newSession: true);
    if (mounted && _chat.error == null) {
      _draft.clear();
      _focus.requestFocus();
    }
  }

  String get _title =>
      _chat.title ??
      (_chat.exchanges.isEmpty
          ? 'Sesión nueva'
          : String.fromCharCodes(
              _chat.exchanges.first.prompt.trim().runes.take(70),
            ));

  bool get _managed => _chat.managed != null;

  void _showSearch() {
    if (!_managed) return;
    showDialog<void>(
      context: context,
      barrierColor: _colors.searchScrim,
      builder: (_) => Theme(
        data: chatTheme(dark: _dark),
        child: ChatSearchDialog(
          sessions: _chat.sessions,
          onOpen: _chat.open,
          colors: _colors,
          actions: {
            'Nueva sesión': _newSession,
            'Resumir la conversación': _chat.compact,
            'Cambiar agente o modelo': _showSelector,
            'Cambiar tema': _toggleTheme,
            if (widget.buildTerminal != null) 'Abrir terminal': _openTerminal,
            if (widget.onOverview case final overview?)
              'Ir a la vista general': () => leaveChat(overview),
            'Ir a configuración': widget.onConfiguration,
          },
        ),
      ),
    );
  }

  Future<void> _showSelector() async {
    if (!_managed || _chat.running || _chat.compacting) return;
    final anchor =
        _selectorAnchor.currentContext?.findRenderObject() as RenderBox?;
    final rect = anchor == null
        ? null
        : anchor.localToGlobal(Offset.zero) & anchor.size;
    final choice = await showGeneralDialog<AgentChoice>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar selector',
      barrierColor: Colors.transparent,
      pageBuilder: (dialog, _, _) => Theme(
        data: chatTheme(dark: _dark),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const gap = ChatLayout.gap;
            final width = (constraints.maxWidth - 2 * gap)
                .clamp(0.0, ChatLayout.selectorWidth)
                .toDouble();
            final rightEdge = rect?.right ?? constraints.maxWidth;
            final desiredBottom = rect == null
                ? gap
                : constraints.maxHeight - rect.top + ChatLayout.rowGap;
            final bottom = desiredBottom
                .clamp(0.0, constraints.maxHeight / 2)
                .toDouble();
            final right = (constraints.maxWidth - rightEdge)
                .clamp(
                  gap,
                  (constraints.maxWidth - width - gap).clamp(
                    gap,
                    double.infinity,
                  ),
                )
                .toDouble();
            final menuWidth = width + gap + ChatLayout.selectorSubmenuWidth;
            return Stack(
              children: [
                Positioned(
                  right: right,
                  left: gap,
                  bottom: bottom,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: ModelSelector(
                      chat: _chat,
                      colors: _colors,
                      flyout: constraints.maxWidth - right - gap >= menuWidth,
                      maxHeight: (constraints.maxHeight - bottom - gap)
                          .clamp(0.0, ChatLayout.selectorMaxHeight)
                          .toDouble(),
                      onSelected: (value) => Navigator.pop(dialog, value),
                      onClose: () => Navigator.pop(dialog),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    if (mounted && choice != null) _chat.select(choice);
  }

  List<ChatAction> get _fileActions => _chat.actions
      .where((action) => action.kind == 'file_change' && action.diff != null)
      .toList();

  void _showChanges() {
    if (_expandedAction != null) {
      _toggleDiff(_expandedAction!);
    } else if (_fileActions.lastOrNull case final action?) {
      _toggleDiff(action.id);
    }
  }

  void _toggleDiff(String actionId) {
    setState(
      () => _expandedAction = _expandedAction == actionId ? null : actionId,
    );
    if (_expandedAction != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_visibleDiff.currentContext case final target? when mounted) {
          Scrollable.ensureVisible(target);
        }
      });
    }
  }

  Future<void> _resolveContext() async {
    final room = _chat.sessionId;
    final prompt = _draft.text;
    final decision = await showDialog<bool>(
      context: context,
      barrierColor: _colors.scrim,
      builder: (dialog) => Theme(
        data: chatTheme(dark: _dark),
        child: DialogFrame(
          title: 'La conversación no cabe en el nuevo modelo',
          content: const Text(
            'Resumir la conversación reduce el contexto enviado al agente. El historial se conserva. El resumen consume cuota.',
          ),
          actions: [
            IconAction(
              label: 'Seguir con el anterior',
              icon: Icons.undo,
              foreground: _colors.ink,
              onPressed: () => Navigator.pop(dialog, false),
            ),
            IconAction(
              label: 'Resumir la conversación y cambiar',
              icon: Icons.compress,
              filled: true,
              onPressed: () => Navigator.pop(dialog, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (decision == false) _chat.select(_chat.previousChoice);
    if (decision == true &&
        await _chat.compact() &&
        mounted &&
        _chat.sessionId == room) {
      _chat.send(prompt, attachments: List.of(_files));
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: chatTheme(dark: _dark),
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true):
            _newSession,
        if (_managed)
          const SingleActivator(LogicalKeyboardKey.keyK, control: true):
              _showSearch,
        if (_canStop)
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (!_composing) unawaited(_chat.stop());
          },
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
          body: ListenableBuilder(
            listenable: _chat,
            builder: (context, _) => LayoutBuilder(builder: _layout),
          ),
        ),
      ),
    ),
  );

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final terminalVisible = _showTerminal && widget.buildTerminal != null;
    final mainWidth = constraints.maxWidth;
    final availableWidth =
        mainWidth -
        ChatLayout.conversationMinWidth -
        ChatLayout.panelResizeExtent;
    final canDockPanel = availableWidth >= ChatLayout.environmentMinWidth;
    final panelVisible = terminalVisible || canDockPanel;
    final maxPanelWidth = availableWidth
        .clamp(ChatLayout.environmentMinWidth, ChatLayout.environmentMaxWidth)
        .toDouble();
    final defaultWidth = terminalVisible
        ? ChatLayout.terminalWidth
        : ChatLayout.environmentWidth;
    final panelWidth = terminalVisible && !canDockPanel
        ? mainWidth / 2
        : (_panelWidth ?? defaultWidth)
              .clamp(ChatLayout.environmentMinWidth, maxPanelWidth)
              .toDouble();
    final showPanel = _showEnvironment && panelVisible;
    final problem = _conversationProblem();
    if (_managed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _chat.setUsageVisible(
            _showEnvironment &&
                !terminalVisible &&
                !_sessionChangesVisible &&
                panelVisible &&
                _chat.room?.projectId != null,
          );
        }
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(
          showNavigation: !widget.sidebarVisible,
          showPanelToggle: panelVisible,
          canDockPanel: canDockPanel,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Material(
                  color: _colors.background,
                  child: Column(
                    children: [
                      if (widget.buildSessionActions case final actions?)
                        actions(_visibleRoom, _chat.running),
                      Expanded(
                        child: _conversation(hasProblem: problem != null),
                      ),
                      _composer(constraints.maxHeight, problem),
                    ],
                  ),
                ),
              ),
              if (showPanel && canDockPanel)
                _PanelResizeHandle(
                  width: panelWidth,
                  canIncrease: panelWidth < maxPanelWidth,
                  canDecrease: panelWidth > ChatLayout.environmentMinWidth,
                  onResize: (width) => setState(() {
                    _panelWidth = width
                        .clamp(ChatLayout.environmentMinWidth, maxPanelWidth)
                        .toDouble();
                  }),
                  onReset: () => setState(() => _panelWidth = null),
                ),
              if (showPanel || _terminalOpened)
                Offstage(
                  offstage: !showPanel,
                  child: SizedBox(
                    width: panelWidth,
                    child: Material(
                      color: _colors.card,
                      child: widget.buildTerminal == null && _changes == null
                          ? _environment()
                          : _rightPanel(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _toggleTheme() {
    if (widget.onToggleTheme case final toggle?) {
      toggle();
    } else {
      setState(() => _darkOverride = !_dark);
    }
  }

  Widget _themeButton() => _iconButton(
    tooltip: _dark ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro',
    glyph: _dark ? _ChatGlyph.sun : _ChatGlyph.moon,
    onPressed: _toggleTheme,
  );

  Widget _iconButton({
    required String tooltip,
    required _ChatGlyph glyph,
    required VoidCallback? onPressed,
    Color? background,
    Color? foreground,
    bool selected = false,
  }) => IconAction.custom(
    label: tooltip,
    borderless: background == null && !selected,
    filled: background != null,
    selected: selected,
    foreground: foreground,
    onPressed: onPressed,
    glyph: glyph.build(
      onPressed == null ? _colors.muted : foreground ?? _colors.muted,
    ),
  );

  Widget _header({
    required bool showNavigation,
    required bool showPanelToggle,
    required bool canDockPanel,
  }) => ScreenHeader(
    compact: true,
    title: _title,
    subtitle: [
      ?_chat.room?.projectName,
      'Rama: $_branchLabel',
      'Local',
    ].join(' · '),
    leading: [
      if (widget.onBack case final back?)
        _iconButton(
          onPressed: () => leaveChat(back),
          tooltip: 'Volver',
          glyph: _ChatGlyph.back,
        ),
    ],
    actions: [
      if (widget.onOverview case final overview? when showNavigation)
        IconAction(
          compact: true,
          label: 'Vista general',
          onPressed: () => leaveChat(overview),
          icon: Icons.dashboard_outlined,
        ),
      if (widget.onProjects case final projects? when showNavigation)
        IconAction(
          compact: true,
          label: 'Cambiar de proyecto',
          onPressed: () => leaveChat(projects),
          icon: Icons.folder_open_outlined,
        ),
      if (showNavigation)
        IconAction(
          compact: true,
          onPressed: widget.onConfiguration,
          label: 'Ir a configuración',
          icon: Icons.settings_outlined,
        ),
      if (showNavigation) ...[
        IconAction(
          compact: true,
          label: 'Nueva sesión',
          icon: Icons.add,
          onPressed: _chat.loading || (!_managed && _chat.running)
              ? null
              : _newSession,
        ),
        _themeButton(),
      ],
      if (_managed && showNavigation)
        _iconButton(
          tooltip: 'Buscar',
          glyph: _ChatGlyph.search,
          onPressed: _showSearch,
        ),
      if (_fileActions.isNotEmpty)
        _iconButton(
          tooltip: _expandedAction == null ? 'Ver cambios' : 'Ocultar cambios',
          glyph: _ChatGlyph.changes,
          selected: _expandedAction != null,
          onPressed: _showChanges,
        ),
      if ((_changes, _chat.sessionId) case (final controller?, final session?))
        _iconButton(
          tooltip: 'Cambios de la sesión',
          glyph: _ChatGlyph.changes,
          selected: _showEnvironment && _sessionChangesVisible,
          onPressed: canDockPanel
              ? _openSessionChanges
              : () => unawaited(
                  showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      child: SizedBox(
                        width: ChatLayout.environmentWidth,
                        height: 500,
                        child: ChangesTab(
                          controller: controller,
                          colors: _colors,
                          session: session,
                          repository: _chat.room?.repositoryPath,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      if (showPanelToggle)
        _iconButton(
          tooltip: 'Mostrar u ocultar panel derecho',
          glyph: _ChatGlyph.panel,
          selected: _showEnvironment,
          onPressed: () => setState(() => _showEnvironment = !_showEnvironment),
        ),
    ],
  );

  void _openSessionChanges() {
    setState(() {
      _showEnvironment = true;
      _sessionChangesVisible = true;
      _showTerminal = false;
    });
    unawaited(_changes!.refresh());
  }

  String get _branchLabel => _chat.repositoryBranch ?? 'no disponible';

  Widget _environment() => ListView(
    padding: WorkspaceLayout.cardPadding,
    children: [
      if (_managed) ...[
        UsagePanel(
          chat: _chat,
          colors: _colors,
          localDateTime: widget.localDateTime,
        ),
        const SizedBox(height: WorkspaceLayout.sectionGap),
      ],
      if (_managed) _divider(),
      Padding(
        padding: const EdgeInsets.only(top: WorkspaceLayout.sectionGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ChatLayout.gap,
          children: [
            Text(
              'Entorno',
              style: BrandTypography.sectionTitle.copyWith(color: _colors.ink),
            ),
            _environmentRow('Equipo', 'Local'),
            if (_chat.room?.repositoryPath case final path?)
              _environmentRow(
                'Carpeta',
                path
                        .split(RegExp(r'[/\\]'))
                        .where((part) => part.isNotEmpty)
                        .lastOrNull ??
                    path,
                tooltip: path,
              ),
            _environmentRow('Rama', _branchLabel),
          ],
        ),
      ),
    ],
  );

  Widget _rightPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: WorkspaceLayout.inset,
        child: Row(
          spacing: WorkspaceLayout.controlGap,
          children: [
            _iconButton(
              tooltip: 'Uso de modelos',
              glyph: _ChatGlyph.usage,
              selected: !_showTerminal && !_sessionChangesVisible,
              onPressed: () => setState(() {
                _showTerminal = false;
                _sessionChangesVisible = false;
              }),
            ),
            if (widget.buildTerminal != null)
              _iconButton(
                tooltip: 'Terminal',
                glyph: _ChatGlyph.terminal,
                selected: _showTerminal,
                onPressed: _openTerminal,
              ),
            if (_changes != null)
              IconAction(
                label: 'Cambios',
                icon: Icons.difference_outlined,
                compact: true,
                selected: _sessionChangesVisible,
                onPressed: _openSessionChanges,
              ),
          ],
        ),
      ),
      _divider(),
      Expanded(
        child: IndexedStack(
          index: _sessionChangesVisible
              ? 2
              : _showTerminal
              ? 1
              : 0,
          sizing: StackFit.expand,
          children: [
            _environment(),
            if (_terminalOpened)
              widget.buildTerminal!(_terminalCommand, _attachTerminalOutput)
            else
              const SizedBox.shrink(),
            if ((_changes, _chat.sessionId) case (
              final controller?,
              final session?,
            ))
              ChangesTab(
                key: ValueKey(session),
                controller: controller,
                colors: _colors,
                session: session,
                repository: _chat.room?.repositoryPath,
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    ],
  );

  Widget _environmentRow(String label, String value, {String? tooltip}) =>
      SurfaceRow(
        child: Row(
          spacing: ChatLayout.gap,
          children: [
            Text(
              label,
              style: ChatTypography.caption.copyWith(color: _colors.muted),
            ),
            Expanded(
              child: Tooltip(
                message: tooltip ?? value,
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (label == 'Rama'
                              ? BrandTypography.code
                              : ChatTypography.navigation)
                          .copyWith(color: _colors.ink),
                ),
              ),
            ),
          ],
        ),
      );

  (String, String, String, VoidCallback) _unavailableAgentProblem() {
    final name = agentName(_chat.choice.agent);
    final status = _chat.agents
        .where((agent) => agent.id == _chat.choice.agent)
        .map((agent) => agent.status)
        .firstOrNull;
    return switch (status) {
      'incompatible' => (
        'Versión incompatible',
        '$name no responde con el formato o protocolo esperado. Los demás agentes siguen funcionando.',
        'Elegir otro agente',
        _showSelector,
      ),
      'timed_out' => (
        'Tiempo agotado al consultar $name',
        'El CLI tardó demasiado en responder al comprobar su estado.',
        'Volver a detectar',
        _chat.refreshAgents,
      ),
      'query_failed' => (
        'No se pudo consultar $name',
        'Falló la ejecución al comprobar el CLI. Comprueba el entorno o vuelve a intentarlo.',
        'Volver a detectar',
        _chat.refreshAgents,
      ),
      _ => (
        'Agente no disponible',
        'Elige un agente disponible o vuelve a detectarlo.',
        'Elegir agente',
        _showSelector,
      ),
    };
  }

  Widget? _conversationProblem() {
    if (_chat.error == 'agent_start_failed') {
      return Notice(
        title: 'No se pudo iniciar la respuesta',
        message: 'No se reintenta ni se cambia de agente automáticamente.',
        actions: [
          if (_managed)
            IconAction(
              label: 'Elegir otro agente',
              icon: Icons.swap_horiz,
              onPressed: _showSelector,
            ),
          if (_chat.canSend && _draft.text.trim().isNotEmpty)
            FilledButton(
              onPressed: _sendDraft,
              child: const Text('Reintentar'),
            ),
        ],
      );
    }
    final (problem, details, action, onAction) = switch (_chat.error) {
      'repository_missing' => (
        'Repositorio sin clonar',
        'No se puede enviar: falta la carpeta del repositorio de especificaciones de este proyecto.',
        'Ir a configuración',
        widget.onConfiguration,
      ),
      'agent_unavailable' => (
        '${agentName(_chat.choice.agent)} no disponible',
        'Comprueba que el CLI oficial está instalado y disponible en el PATH.',
        'Volver a detectar',
        _chat.prepare,
      ),
      'agent_incompatible' => (
        'Versión incompatible',
        'Ese agente queda como no disponible; los demás siguen funcionando.',
        'Elegir otro agente',
        _showSelector,
      ),
      'context_too_large' => (
        'La conversación no cabe en el nuevo modelo',
        'Compacta la conversación antes de enviar. El historial se conserva.',
        'Ver opciones',
        _resolveContext,
      ),
      'attachment_unsupported' when _files.isNotEmpty => (
        'Hay un adjunto incompatible',
        'Retira el archivo incompatible o elige otro agente antes de enviar.',
        'Elegir agente',
        _showSelector,
      ),
      'attachment_unsupported' => (
        'El agente no admite parte de los adjuntos anteriores',
        'Puedes continuar sin los adjuntos incompatibles.',
        'Enviar sin esos adjuntos',
        () => _chat.send(
          _draft.text,
          attachments: List.of(_files),
          confirmPartialContext: true,
        ),
      ),
      'compaction_failed' => (
        'Falló la compactación',
        'El contexto anterior se conserva sin cambios.',
        'Intentar de nuevo',
        _chat.compact,
      ),
      'response_in_progress' => (
        'Ya hay una respuesta en curso',
        null,
        null,
        null,
      ),
      'stop_failed' => ('No se pudo solicitar la detención', null, null, null),
      'chat_storage_error' => (
        'No se pudo acceder al almacenamiento del chat',
        null,
        'Volver a cargar',
        _chat.prepare,
      ),
      final String _ => ('No se pudo iniciar la respuesta', null, null, null),
      null when _chat.room != null && _chat.room!.repositoryPath == null => (
        'Repositorio sin clonar',
        'No se puede enviar: falta la carpeta del repositorio de especificaciones de este proyecto.',
        'Ir a configuración',
        widget.onConfiguration,
      ),
      null
          when !_managed && _chat.room != null && !_chat.room!.agentAvailable =>
        (
          'Claude Code no disponible',
          'Comprueba que el CLI oficial está instalado y disponible en el PATH.',
          'Volver a detectar',
          _chat.prepare,
        ),
      null
          when _managed &&
              !_chat.discovering &&
              _chat.agents.isNotEmpty &&
              !_chat.agents.any(
                (agent) => agent.id == _chat.choice.agent && agent.available,
              ) =>
        _unavailableAgentProblem(),
      _ => (null, null, null, null),
    };
    if (problem == null) return null;
    return _notice(
      problem,
      details: details,
      action: action,
      onAction: onAction,
    );
  }

  Widget _conversation({required bool hasProblem}) {
    final exchanges = _chat.exchanges;
    if (_chat.loading && exchanges.isEmpty) {
      return const Padding(
        padding: ChatLayout.emptyPadding,
        child: Center(child: StateCard.loading(title: 'Cargando la sesión…')),
      );
    }
    if (exchanges.isEmpty && !hasProblem) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: SingleChildScrollView(
          padding: ChatLayout.emptyPadding,
          child: _conversationWidth(
            StateCard.empty(
              title: '¿Qué hacemos hoy en el proyecto?',
              message: 'El primer mensaje dará título a la sesión.',
              actions: [
                if (_chat.canSend)
                  for (final suggestion in const [
                    'Resumir las especificaciones',
                    'Revisar cambios pendientes',
                  ])
                    OutlinedButton(
                      child: Text(suggestion),
                      onPressed: () {
                        _draft.value = TextEditingValue(
                          text: suggestion,
                          selection: TextSelection.collapsed(
                            offset: suggestion.length,
                          ),
                        );
                        _focus.requestFocus();
                      },
                    ),
              ],
            ),
          ),
        ),
      );
    }
    return ListView(
      controller: _scroll,
      padding: ChatLayout.transcriptPadding,
      children: [
        if (_chat.summary case final summary?)
          _conversationWidth(
            _notice(
              _chat.automaticSummary
                  ? 'Contexto compactado automáticamente'
                  : 'Contexto compactado',
              details: summary,
              tone: StatusTone.neutral,
            ),
          ),
        for (final exchange in exchanges)
          _conversationWidth(_exchange(exchange)),
      ],
    );
  }

  Widget _exchange(ChatExchange exchange) => Padding(
    padding: const EdgeInsets.only(bottom: ChatLayout.exchangeGap),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ChatLayout.gap,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: LayoutBuilder(
            builder: (context, constraints) => ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * ChatLayout.promptWidthFactor,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _colors.selected,
                  borderRadius: ChatLayout.promptRadius,
                ),
                child: Padding(
                  padding: ChatLayout.promptPadding,
                  child: SelectableText(
                    exchange.prompt,
                    style: ChatTypography.transcript.copyWith(
                      color: _colors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          spacing: ChatLayout.gap,
          children: [
            ExcludeSemantics(
              child: Container(
                width: ChatLayout.badgeSize,
                height: ChatLayout.badgeSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _colors.badge,
                  borderRadius: ChatLayout.badgeRadius,
                ),
                child: Text(switch (exchange.agent) {
                  'codex' => 'CX',
                  'antigravity' => 'AG',
                  _ => 'CC',
                }, style: ChatTypography.badge.copyWith(color: _colors.white)),
              ),
            ),
            Text(
              agentName(exchange.agent),
              style: ChatTypography.emphasized.copyWith(color: _colors.ink),
            ),
            if (exchange.model case final model?)
              Flexible(
                child: Text(
                  model,
                  overflow: TextOverflow.ellipsis,
                  style: ChatTypography.caption.copyWith(color: _colors.muted),
                ),
              ),
          ],
        ),
        for (final action in _chat.actions.where(
          (action) => action.messageId == exchange.messageId,
        )) ...[
          AgentActionRow(
            action: action,
            colors: _colors,
            expanded: _expandedAction == action.id,
            onToggleDiff: () => _toggleDiff(action.id),
          ),
          if (_expandedAction == action.id && action.diff != null)
            AgentDiff(
              key: _visibleDiff,
              action: action,
              colors: _colors,
              onClose: () => _toggleDiff(action.id),
            ),
        ],
        if (exchange.response.isNotEmpty)
          ChatMarkdown(
            text: exchange.response,
            colors: _colors,
            onTerminal:
                widget.buildTerminal != null &&
                    exchange.status == ChatResponseStatus.completed
                ? _openTerminal
                : null,
          ),
        if (exchange.status == ChatResponseStatus.streaming)
          Semantics(
            liveRegion: true,
            child: Row(
              spacing: ChatLayout.gap,
              children: [
                Container(
                  width: ChatLayout.statusDot,
                  height: ChatLayout.statusDot,
                  decoration: BoxDecoration(
                    color: _colors.button,
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  '${agentName(exchange.agent)} está trabajando…',
                  style: ChatTypography.caption.copyWith(color: _colors.muted),
                ),
              ],
            ),
          ),
        if (exchange.status == ChatResponseStatus.stopped)
          Text(
            'Respuesta detenida',
            style: ChatTypography.caption.copyWith(color: _colors.muted),
          ),
      ],
    ),
  );

  Widget _responseProblem(ChatExchange exchange) => _notice(
    exchange.unknownSession
        ? 'Sesión no reconocida por el agente'
        : exchange.authenticationRequired
        ? 'Agente sin sesión iniciada'
        : exchange.status == ChatResponseStatus.rejected
        ? 'Rechazo por cuota o política'
        : 'El agente terminó de forma inesperada',
    details: exchange.unknownSession
        ? 'El historial sigue visible, pero el agente ya no puede continuarla.'
        : exchange.authenticationRequired
        ? 'Inicia sesión en el agente fuera de Umbrella y vuelve a intentarlo.'
        : exchange.status == ChatResponseStatus.failed
        ? 'Se conserva lo recibido hasta ahora.'
        : 'No se reintenta ni se cambia de agente automáticamente.',
    providerMessage: exchange.providerMessage,
    tone: exchange.status == ChatResponseStatus.rejected
        ? StatusTone.warning
        : StatusTone.error,
    action: exchange.unknownSession
        ? 'Crear sesión nueva'
        : exchange.status == ChatResponseStatus.failed ||
              exchange.authenticationRequired
        ? 'Reintentar'
        : _managed
        ? 'Elegir otro agente'
        : null,
    onAction: exchange.unknownSession
        ? _newSession
        : exchange.status == ChatResponseStatus.rejected &&
              !exchange.authenticationRequired &&
              _managed
        ? _showSelector
        : _chat.canSend
        ? () => _chat.send(exchange.prompt)
        : null,
  );

  Widget _notice(
    String title, {
    String? details,
    String? providerMessage,
    String? action,
    VoidCallback? onAction,
    StatusTone tone = StatusTone.error,
  }) => Notice(
    title: title,
    message: details,
    tone: tone,
    details: providerMessage == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Mensaje del agente:'),
              SelectableText(providerMessage),
            ],
          ),
    actions: [
      if (action != null)
        OutlinedButton(onPressed: onAction, child: Text(action)),
    ],
  );

  Widget _composer(double availableHeight, Widget? problem) {
    final notices = [
      for (final exchange in _chat.exchanges) ...[
        if (exchange.reroutedModel case final model?)
          _notice(
            'El agente respondió con otro modelo',
            details: model,
            tone: StatusTone.warning,
          ),
        if (exchange.status == ChatResponseStatus.rejected ||
            exchange.status == ChatResponseStatus.failed)
          _responseProblem(exchange),
      ],
      ?problem,
    ];
    return Padding(
      padding: ChatLayout.composerInset,
      child: _conversationWidth(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_chat.managed case final gateway?)
              ValueListenableBuilder(
                valueListenable: _draft,
                builder: (context, value, _) {
                  if (!value.text.startsWith('/') ||
                      value.text.contains(RegExp(r'\s'))) {
                    return const SizedBox.shrink();
                  }
                  return SkillMenu(
                    key: _skillMenu,
                    agent: _chat.choice.agent,
                    load: () => gateway.skills(_chat.choice.agent),
                    query: value.text,
                    colors: _colors,
                    onSelected: (text) {
                      _draft.value = TextEditingValue(
                        text: text,
                        selection: TextSelection.collapsed(offset: text.length),
                      );
                      _focus.requestFocus();
                    },
                    onCompact: _chat.exchanges.isEmpty || _chat.running
                        ? null
                        : () {
                            _draft.clear();
                            unawaited(_chat.compact());
                          },
                  );
                },
              ),
            if (notices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(
                  bottom: WorkspaceLayout.controlGap,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: availableHeight * ChatLayout.noticeHeightFactor,
                  ),
                  child: ListView(
                    primary: false,
                    reverse: true,
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    children: [
                      for (final notice in notices.reversed)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: WorkspaceLayout.gap,
                          ),
                          child: notice,
                        ),
                    ],
                  ),
                ),
              ),
            ListenableBuilder(
              listenable: _focus,
              builder: (context, child) => SurfaceCard(
                highlighted: _focus.hasFocus,
                padding: ChatLayout.composerPadding,
                child: child!,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_files.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: DraftAttachments(
                        paths: _files,
                        colors: _colors,
                        onRemove: _chat.awaitingStart
                            ? null
                            : (path) => setState(() => _files.remove(path)),
                      ),
                    ),
                  Focus(
                    onKeyEvent: _onComposerKey,
                    skipTraversal: true,
                    child: Semantics(
                      label: 'Mensaje para el agente',
                      child: TextField(
                        controller: _draft,
                        focusNode: _focus,
                        readOnly: _chat.awaitingStart,
                        minLines: 2,
                        maxLines: 5,
                        style: ChatTypography.input.copyWith(
                          color: _colors.ink,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Pide algo al agente · / para skills',
                          hintStyle: ChatTypography.input.copyWith(
                            color: _colors.muted,
                          ),
                          isDense: true,
                          contentPadding: ChatLayout.inputPadding,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: ChatLayout.tightGap,
                    children: [
                      if (_managed) ...[
                        _iconButton(
                          onPressed: _chat.awaitingStart
                              ? null
                              : _pickAttachments,
                          tooltip: 'Adjuntar imágenes o archivos',
                          glyph: _ChatGlyph.attach,
                        ),
                        ValueListenableBuilder(
                          valueListenable: _draft,
                          builder: (context, value, _) => IconAction(
                            borderless: true,
                            label: 'Usar una skill',
                            onPressed:
                                _chat.awaitingStart ||
                                    value.text.trim().isNotEmpty
                                ? null
                                : () {
                                    _draft.value = const TextEditingValue(
                                      text: '/',
                                      selection: TextSelection.collapsed(
                                        offset: 1,
                                      ),
                                    );
                                    _focus.requestFocus();
                                  },
                            icon: Icons.bolt_outlined,
                          ),
                        ),
                      ],
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: KeyedSubtree(
                            key: _selectorAnchor,
                            child: _managed
                                ? _modelButton(
                                    onPressed:
                                        !_chat.running && !_chat.compacting
                                        ? _showSelector
                                        : null,
                                  )
                                : StatusChip(label: _chat.choice.label),
                          ),
                        ),
                      ),
                      if (_chat.running)
                        _iconButton(
                          onPressed: _canStop ? _chat.stop : null,
                          tooltip: 'Detener',
                          glyph: _ChatGlyph.stop,
                          background: _colors.button,
                          foreground: _colors.onButton,
                        )
                      else
                        ValueListenableBuilder(
                          valueListenable: _draft,
                          builder: (context, value, _) => _iconButton(
                            onPressed:
                                _chat.canSend &&
                                    value.text.trim().isNotEmpty &&
                                    !_composing
                                ? _sendDraft
                                : null,
                            tooltip: 'Enviar',
                            glyph: _ChatGlyph.send,
                            background: _colors.button,
                            foreground: _colors.onButton,
                          ),
                        ),
                    ],
                  ),
                  if (_chat.awaitingStart)
                    const StateCard.loading(
                      title: 'Iniciando la respuesta…',
                      compact: true,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: ChatLayout.gap),
              child: const Notice(
                title:
                    'Los agentes actúan con todos los permisos, sin pedir aprobación',
                compact: true,
                tone: StatusTone.warning,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modelButton({required VoidCallback? onPressed}) => TextButton(
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ChatLayout.tightGap,
      children: [
        Flexible(
          child: Text(
            _chat.choice.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Icon(Icons.expand_more, size: ChatLayout.iconSize),
      ],
    ),
  );

  Widget _conversationWidth(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: ChatLayout.conversationWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );

  Widget _divider() => Divider(
    height: ChatLayout.lineWidth,
    thickness: ChatLayout.lineWidth,
    color: _colors.line,
  );
}

class _PanelResizeHandle extends StatefulWidget {
  const _PanelResizeHandle({
    required this.width,
    required this.canIncrease,
    required this.canDecrease,
    required this.onResize,
    required this.onReset,
  });

  final double width;
  final bool canIncrease;
  final bool canDecrease;
  final ValueChanged<double> onResize;
  final VoidCallback onReset;

  @override
  State<_PanelResizeHandle> createState() => _PanelResizeHandleState();
}

class _PanelResizeHandleState extends State<_PanelResizeHandle> {
  double _dragWidth = 0;
  bool _focused = false;

  void _increase() =>
      widget.onResize(widget.width + ChatLayout.panelResizeStep);
  void _decrease() =>
      widget.onResize(widget.width - ChatLayout.panelResizeStep);

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowLeft): _increase,
      const SingleActivator(LogicalKeyboardKey.arrowRight): _decrease,
      const SingleActivator(LogicalKeyboardKey.home): widget.onReset,
    },
    child: Focus(
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: Semantics(
        label: 'Cambiar el ancho del panel derecho',
        value: '${widget.width.round()} píxeles',
        increasedValue: widget.canIncrease
            ? '${(widget.width + ChatLayout.panelResizeStep).round()} píxeles'
            : null,
        decreasedValue: widget.canDecrease
            ? '${(widget.width - ChatLayout.panelResizeStep).round()} píxeles'
            : null,
        onIncrease: widget.canIncrease ? _increase : null,
        onDecrease: widget.canDecrease ? _decrease : null,
        child: Tooltip(
          message:
              'Arrastra o usa las flechas para cambiar el ancho · doble clic o Inicio para restablecer',
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeColumn,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _dragWidth = widget.width,
              onHorizontalDragUpdate: (details) {
                _dragWidth -= details.delta.dx;
                widget.onResize(_dragWidth);
              },
              onDoubleTap: widget.onReset,
              child: Container(
                width: ChatLayout.panelResizeExtent,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  border: Border(
                    left: BorderSide(
                      width: _focused
                          ? WorkspaceLayout.focusWidth
                          : ChatLayout.lineWidth,
                      color: _focused
                          ? context.palette.button
                          : context.palette.line,
                    ),
                  ),
                ),
                child: Container(
                  width: ChatLayout.panelGripWidth,
                  height: ChatLayout.panelGripHeight,
                  color: _focused
                      ? context.palette.button
                      : context.palette.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

enum _ChatGlyph {
  terminal('M5 7l5 5-5 5M12 18h7'),
  usage('M4 18a9 9 0 1 1 16 0M12 14l4-4'),
  attach(
    'M21 11l-9 9a5 5 0 0 1-7-7l9-9a3.5 3.5 0 0 1 5 5l-9 9a2 2 0 0 1-3-3l8-8',
  ),
  search('M10 18a8 8 0 1 1 0-16 8 8 0 0 1 0 16Zm5.5-2.5L22 22'),
  changes('M12 4v8M8 8h8M8 18h8'),
  moon('M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z'),
  sun(
    'M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5M16 12a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z',
  ),
  panel(
    'M15 4v16M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2Z',
  ),
  send('M12 19V5m-6 6 6-6 6 6'),
  stop('M7 7h10v10H7z', filled: true),
  back('M20 12H4m7-7-7 7 7 7');

  const _ChatGlyph(this.path, {this.filled = false});
  final String path;
  final bool filled;

  Widget build(Color color) => SvgPicture.string(
    '<svg viewBox="0 0 24 24">'
    '<path d="$path" ${filled ? 'fill="white"' : 'fill="none" stroke="white" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"'}/>'
    '</svg>',
    width: ChatLayout.iconSize,
    height: ChatLayout.iconSize,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
