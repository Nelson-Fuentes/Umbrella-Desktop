import 'dart:async';
import 'package:file_picker/file_picker.dart';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/session_note_approval.dart';
import '../../../../app/theme/typography.dart';
import '../../application/chat_controller.dart';
import '../../application/changes_controller.dart';
import 'changes_tab.dart';
import 'widgets/agent_action.dart';
import 'widgets/chat_markdown.dart';
import 'widgets/composer.dart';
import 'widgets/model_selector.dart';
import 'widgets/session_sidebar.dart';
import 'widgets/skill_menu.dart';
import 'widgets/usage_panel.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.gateway,
    required this.onConfiguration,
    this.displayName,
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
  });

  final ChatGateway gateway;
  final SessionNoteApproval? noteApproval;
  final VoidCallback onConfiguration;
  final VoidCallback? onOverview;
  final VoidCallback? onBack;
  final VoidCallback? onProjects;
  final String? initialSession;
  final String? initialDraft;
  final bool sendInitialDraft;
  final Widget Function(String? sessionId, bool running)? buildSessionActions;
  final bool startNewSession;
  final String? displayName;
  final DateTime Function(int seconds)? localDateTime;
  final Future<List<String>> Function()? chooseAttachments;
  final Widget Function(
    ValueNotifier<String?> commands,
    ValueChanged<String> onAttachOutput,
  )?
  buildTerminal;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final _changes = switch (widget.gateway) {
    final SessionChangesGateway gateway => ChangesController(gateway, widget.noteApproval),
    _ => null,
  };
  late final _chat = ChatController(widget.gateway, onChangesUpdated: (session) => _changes?.changed(session));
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
  int _acceptedPrompts = 0;
  String? _visibleRoom;
  final _selectorAnchor = GlobalKey();

  Future<void> _leaveChat(VoidCallback navigate) async {
    if (_chat.hasPendingResponses) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hay respuestas en curso'),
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
    _chat.removeListener(_conversationChanged);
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
    if (switched && _visibleRoom == widget.initialSession && _initialDraft != null) {
      _draft.text = _initialDraft!;
      _initialDraft = null;
    } else if (switched || (accepted && _draft.text == _chat.exchanges.last.prompt)) {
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
          chat: _chat,
          colors: _colors,
          actions: {
            'Nueva sesión': _newSession,
            'Resumir la conversación': _chat.compact,
            'Cambiar agente o modelo': _showSelector,
            'Cambiar tema': () => setState(() => _darkOverride = !_dark),
            if (widget.buildTerminal != null) 'Abrir terminal': _openTerminal,
            if (widget.onOverview case final overview?)
              'Ir a la vista general': () => _leaveChat(overview),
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
            return Stack(
              children: [
                Positioned(
                  width: width,
                  right: (constraints.maxWidth - rightEdge)
                      .clamp(
                        gap,
                        (constraints.maxWidth - width - gap).clamp(
                          gap,
                          double.infinity,
                        ),
                      )
                      .toDouble(),
                  bottom: bottom,
                  child: ModelSelector(
                    chat: _chat,
                    colors: _colors,
                    maxHeight: (constraints.maxHeight - bottom - gap)
                        .clamp(0.0, ChatLayout.selectorMaxHeight)
                        .toDouble(),
                    onSelected: (value) => Navigator.pop(dialog, value),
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
        child: AlertDialog(
          constraints: const BoxConstraints(maxWidth: ChatLayout.dialogWidth),
          backgroundColor: _colors.card,
          shape: const RoundedRectangleBorder(
            borderRadius: ChatLayout.overlayRadius,
          ),
          title: Text(
            'La conversación no cabe en el nuevo modelo',
            style: ChatTypography.dialogTitle.copyWith(color: _colors.ink),
          ),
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
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
          body: Padding(
            padding: ChatLayout.shellPadding,
            child: ListenableBuilder(
              listenable: _chat,
              builder: (context, _) => LayoutBuilder(
                builder: (context, constraints) {
                  final terminalVisible =
                      _showTerminal && widget.buildTerminal != null;
                  final panelWidth = terminalVisible
                      ? ChatLayout.terminalWidth
                      : ChatLayout.environmentWidth;
                  final sidebarVisible =
                      constraints.maxWidth >=
                      ChatLayout.sidebarWidth +
                          ChatLayout.conversationMinWidth +
                          ChatLayout.gap +
                          (terminalVisible ? panelWidth + ChatLayout.gap : 0);
                  final environmentVisible =
                      terminalVisible ||
                      constraints.maxWidth >=
                          ChatLayout.sidebarWidth +
                              ChatLayout.conversationMinWidth +
                              panelWidth +
                              ChatLayout.gap * 2;
                  if (_managed) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        _chat.setUsageVisible(
                          _showEnvironment &&
                              !terminalVisible &&
                              !_sessionChangesVisible &&
                              environmentVisible &&
                              _chat.room?.projectId != null,
                        );
                      }
                    });
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: ChatLayout.gap,
                    children: [
                      if (sidebarVisible)
                        SizedBox(
                          width: ChatLayout.sidebarWidth,
                          child: _sidebar(),
                        ),
                      Expanded(
                        child: _panel(
                          _colors.background,
                          Column(
                            children: [
                              _header(
                                showNavigation: !sidebarVisible,
                                showPanelToggle: environmentVisible,
                              ),
                              _divider(),
                              if (widget.buildSessionActions case final actions?)
                                actions(_visibleRoom, _chat.running),
                              Expanded(child: _conversation()),
                              _composer(),
                            ],
                          ),
                        ),
                      ),
                      if ((_showEnvironment && environmentVisible) ||
                          _terminalOpened)
                        Offstage(
                          offstage: !_showEnvironment || !environmentVisible,
                          child: SizedBox(
                            width: terminalVisible
                                ? panelWidth
                                      .clamp(0.0, constraints.maxWidth / 2)
                                      .toDouble()
                                : panelWidth,
                            child: widget.buildTerminal == null && _changes == null
                                ? _environment()
                                : _rightPanel(),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _panel(Color color, Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: ChatLayout.panelRadius,
      boxShadow: [
        BoxShadow(
          color: _colors.panelShadow,
          offset: ChatLayout.panelShadowOffset,
          blurRadius: ChatLayout.panelShadowBlur,
        ),
      ],
    ),
    child: Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: ChatLayout.panelRadius,
        side: BorderSide(color: _colors.line),
      ),
      child: child,
    ),
  );

  Widget _sidebar() => _panel(
    _colors.sidebar,
    Padding(
      padding: ChatLayout.sidebarPadding,
      child: CustomScrollView(
        slivers: [
          SliverList.list(
            children: [
              Padding(
                padding: ChatLayout.brandPadding,
                child: Row(
                  spacing: ChatLayout.gap,
                  children: [
                    SvgPicture.asset(
                      _colors.logo,
                      width: ChatLayout.logoWidth,
                      height: ChatLayout.logoHeight,
                      excludeFromSemantics: true,
                    ),
                    Expanded(
                      child: Text(
                        'Umbrella',
                        style: ChatTypography.wordmark.copyWith(
                          color: _colors.ink,
                        ),
                      ),
                    ),
                    _themeButton(),
                  ],
                ),
              ),
              _navRow(
                'Nueva sesión',
                icon: Icons.add,
                emphasized: true,
                shortcut: 'Ctrl N',
                onPressed: _chat.loading || (!_managed && _chat.running)
                    ? null
                    : _newSession,
              ),
              const SizedBox(height: ChatLayout.navGap),
              if (_managed)
                _navRow(
                  'Buscar',
                  icon: Icons.search,
                  shortcut: 'Ctrl K',
                  onPressed: _showSearch,
                ),
              if (widget.onOverview case final overview?)
                _navRow(
                  'Vista general',
                  icon: Icons.dashboard_outlined,
                  onPressed: () => _leaveChat(overview),
                ),
              if (widget.onProjects case final projects?)
                _navRow(
                  'Proyectos',
                  icon: Icons.folder_open_outlined,
                  onPressed: () => _leaveChat(projects),
                ),
              _navRow(
                'Configuración',
                icon: Icons.settings_outlined,
                onPressed: widget.onConfiguration,
              ),
              if (_managed)
                SessionSidebar(chat: _chat, colors: _colors)
              else ...[
                Padding(
                  padding: ChatLayout.groupPadding,
                  child: Text(
                    'HOY',
                    style: ChatTypography.section.copyWith(
                      color: _colors.muted,
                    ),
                  ),
                ),
                _navRow(_title, selected: true, emphasized: true),
              ],
            ],
          ),
          if (widget.displayName case final name? when name.trim().isNotEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _footer(name),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _navRow(
    String label, {
    IconData? icon,
    String? shortcut,
    VoidCallback? onPressed,
    bool selected = false,
    bool emphasized = false,
  }) {
    final color = onPressed == null && icon != null
        ? _colors.muted
        : _colors.ink;
    return Semantics(
      selected: selected ? true : null,
      child: Material(
        color: selected
            ? _colors.selected
            : shortcut != null
            ? _colors.card
            : _colors.sidebar,
        shape: RoundedRectangleBorder(
          borderRadius: ChatLayout.controlRadius,
          side: selected || shortcut != null
              ? BorderSide(color: _colors.line)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: ChatLayout.controlRadius,
          hoverColor: _colors.selected,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: ChatLayout.navHeight),
            child: Padding(
              padding: ChatLayout.navPadding,
              child: Row(
                spacing: ChatLayout.gap,
                children: [
                  if (icon == Icons.add)
                    _ChatGlyph.add.build(color)
                  else if (icon != null)
                    Icon(icon, color: color, size: ChatLayout.iconSize),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (emphasized
                                  ? ChatTypography.emphasized
                                  : ChatTypography.navigation)
                              .copyWith(color: color),
                    ),
                  ),
                  if (shortcut != null)
                    Text(
                      shortcut,
                      style: ChatTypography.caption.copyWith(
                        color: _colors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer(String name) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _divider(),
      Padding(
        padding: ChatLayout.footerPadding,
        child: Row(
          spacing: ChatLayout.gap,
          children: [
            CircleAvatar(
              radius: ChatLayout.avatarSize / 2,
              backgroundColor: _colors.badge,
              child: Text(
                name.trim().characters.first.toUpperCase(),
                style: ChatTypography.avatar.copyWith(color: _colors.white),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ChatTypography.emphasized.copyWith(
                      color: _colors.ink,
                    ),
                  ),
                  Text(
                    'Este equipo',
                    style: ChatTypography.caption.copyWith(
                      color: _colors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _themeButton() => _iconButton(
    tooltip: _dark ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro',
    glyph: _dark ? _ChatGlyph.sun : _ChatGlyph.moon,
    onPressed: () => setState(() => _darkOverride = !_dark),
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
    compact: true,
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
  }) => SizedBox(
    height: ChatLayout.headerHeight,
    child: Padding(
      padding: ChatLayout.headerPadding,
      child: Row(
        spacing: ChatLayout.rowGap,
        children: [
          if (widget.onBack case final back?)
            _iconButton(
              onPressed: () => _leaveChat(back),
              tooltip: 'Volver',
              glyph: _ChatGlyph.back,
            ),
          if (widget.onOverview case final overview? when showNavigation)
            IconAction(
              compact: true,
              label: 'Vista general',
              onPressed: () => _leaveChat(overview),
              icon: Icons.dashboard_outlined,
            ),
          if (widget.onProjects case final projects? when showNavigation)
            IconAction(
              compact: true,
              label: 'Cambiar de proyecto',
              onPressed: () => _leaveChat(projects),
              icon: Icons.folder_open_outlined,
            ),
          if (showNavigation)
            IconAction(
              compact: true,
              onPressed: widget.onConfiguration,
              label: 'Ir a configuración',
              icon: Icons.settings_outlined,
            ),
          Expanded(
            child: Row(
              spacing: ChatLayout.rowGap,
              children: [
                Flexible(
                  flex: 3,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (_chat.room?.projectName case final name?)
                          TextSpan(
                            text: '$name /  ',
                            style: ChatTypography.caption.copyWith(
                              color: _colors.muted,
                            ),
                          ),
                        TextSpan(
                          text: _title,
                          style: ChatTypography.header.copyWith(
                            color: _colors.ink,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Flexible(child: _branchChip()),
              ],
            ),
          ),
          if (showNavigation) ...[
            OutlinedButton.icon(
              onPressed: _chat.loading || (!_managed && _chat.running)
                  ? null
                  : _newSession,
              label: const Text('Nueva sesión'),
              icon: const Icon(Icons.add, size: 16),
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
              tooltip: _expandedAction == null
                  ? 'Ver cambios'
                  : 'Ocultar cambios',
              glyph: _ChatGlyph.changes,
              selected: _expandedAction != null,
              onPressed: _showChanges,
            ),
          if ((_changes, _chat.sessionId) case (final controller?, final session?) when !showPanelToggle)
            _iconButton(
              tooltip: 'Cambios de la sesión',
              glyph: _ChatGlyph.changes,
              onPressed: () => unawaited(showDialog<void>(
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
              )),
            ),
          if (showPanelToggle)
            _iconButton(
              tooltip: 'Mostrar u ocultar panel derecho',
              glyph: _ChatGlyph.panel,
              selected: _showEnvironment,
              background: _showEnvironment ? _colors.selected : null,
              onPressed: () =>
                  setState(() => _showEnvironment = !_showEnvironment),
            ),
        ],
      ),
    ),
  );

  String get _branchLabel => _chat.repositoryBranch ?? 'no disponible';

  Widget _branchChip() => Tooltip(
    message: 'Rama: $_branchLabel',
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ChatLayout.branchChipMaxWidth,
        minHeight: ChatLayout.chipHeight,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _colors.card,
          border: Border.all(color: _colors.line),
          borderRadius: ChatLayout.controlRadius,
        ),
        child: Padding(
          padding: ChatLayout.chipPadding,
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              _branchLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ChatTypography.chip.copyWith(color: _colors.ink),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _environment() => _panel(
    _colors.sidebar,
    ListView(
      padding: ChatLayout.cardInset,
      children: [
        if (_managed) ...[
          UsagePanel(
            chat: _chat,
            colors: _colors,
            localDateTime: widget.localDateTime,
          ),
          const SizedBox(height: ChatLayout.gap),
        ],
        _card(
          radius: ChatLayout.cardRadius,
          shadowColor: _colors.cardShadow,
          shadowOffset: ChatLayout.cardShadowOffset,
          shadowBlur: ChatLayout.cardShadowBlur,
          Padding(
            padding: ChatLayout.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ChatLayout.gap,
              children: [
                Text(
                  'ENTORNO',
                  style: ChatTypography.section.copyWith(color: _colors.muted),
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
        ),
      ],
    ),
  );

  Widget _rightPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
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
          if (widget.buildTerminal != null) _iconButton(
            tooltip: 'Terminal',
            glyph: _ChatGlyph.terminal,
            selected: _showTerminal,
            onPressed: _openTerminal,
          ),
          if (_changes != null)
            IconAction(
              label: 'Cambios', icon: Icons.difference_outlined, compact: true,
              selected: _sessionChangesVisible,
              onPressed: () {
                setState(() {
                  _sessionChangesVisible = true;
                  _showTerminal = false;
                });
                unawaited(_changes.refresh());
              },
            ),
        ],
      ),
      Expanded(
        child: IndexedStack(
          index: _sessionChangesVisible ? 2 : _showTerminal ? 1 : 0,
          sizing: StackFit.expand,
          children: [
            _environment(),
            if (_terminalOpened)
              widget.buildTerminal!(_terminalCommand, _attachTerminalOutput)
            else
              const SizedBox.shrink(),
            if ((_changes, _chat.sessionId) case (final controller?, final session?))
              ChangesTab(
                key: ValueKey(session), controller: controller, colors: _colors, session: session,
                repository: _chat.room?.repositoryPath,
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    ],
  );

  Widget _environmentRow(String label, String value, {String? tooltip}) => Row(
    spacing: ChatLayout.gap,
    children: [
      Text(label, style: ChatTypography.caption.copyWith(color: _colors.muted)),
      Expanded(
        child: Tooltip(
          message: tooltip ?? value,
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ChatTypography.navigation.copyWith(color: _colors.ink),
          ),
        ),
      ),
    ],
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

  Widget _conversation() {
    final exchanges = _chat.exchanges;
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

    if (_chat.loading && exchanges.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (exchanges.isEmpty && problem == null) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: SingleChildScrollView(
          padding: ChatLayout.emptyPadding,
          child: Column(
            spacing: ChatLayout.gap,
            children: [
              Text(
                '¿Qué hacemos hoy en el proyecto?',
                textAlign: TextAlign.center,
                style: ChatTypography.emptyTitle.copyWith(color: _colors.ink),
              ),
              Text(
                'El primer mensaje dará título a la sesión.',
                textAlign: TextAlign.center,
                style: ChatTypography.caption.copyWith(color: _colors.muted),
              ),
              if (_chat.canSend)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: ChatLayout.rowGap,
                  runSpacing: ChatLayout.rowGap,
                  children: [
                    for (final suggestion in const [
                      'Resumir las especificaciones',
                      'Revisar cambios pendientes',
                    ])
                      _chip(
                        suggestion,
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
            ],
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
            ),
          ),
        for (final exchange in exchanges)
          _conversationWidth(_exchange(exchange)),
        if (problem != null)
          _conversationWidth(
            _notice(
              problem,
              details: details,
              action: action,
              onAction: onAction,
            ),
          ),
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
                  color: _colors.soft,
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
        if (exchange.reroutedModel case final model?)
          _notice('El agente respondió con otro modelo', details: model),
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
        if (exchange.status == ChatResponseStatus.rejected ||
            exchange.status == ChatResponseStatus.failed)
          _notice(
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
            warning: exchange.status == ChatResponseStatus.rejected,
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
          ),
      ],
    ),
  );

  Widget _notice(
    String title, {
    String? details,
    String? providerMessage,
    String? action,
    VoidCallback? onAction,
    bool warning = false,
  }) => Semantics(
    liveRegion: true,
    child: Container(
      decoration: BoxDecoration(
        color: warning ? _colors.warning : _colors.card,
        border: Border.all(color: warning ? _colors.danger : _colors.line),
        borderRadius: ChatLayout.noticeRadius,
      ),
      padding: ChatLayout.noticePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ChatLayout.gap,
        children: [
          Text(
            title,
            style: ChatTypography.noticeTitle.copyWith(color: _colors.ink),
          ),
          if (providerMessage != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mensaje del agente:',
                  style: ChatTypography.noticeBody.copyWith(color: _colors.ink),
                ),
                SelectableText(
                  providerMessage,
                  style: ChatTypography.noticeBody.copyWith(color: _colors.ink),
                ),
              ],
            ),
          if (details != null)
            Text(
              details,
              style: ChatTypography.noticeBody.copyWith(color: _colors.ink),
            ),
          if (action != null)
            Align(
              alignment: Alignment.centerLeft,
              child: IconAction(
                label: action,
                icon: Icons.refresh,
                foreground: _colors.ink,
                onPressed: onAction,
              ),
            ),
        ],
      ),
    ),
  );

  Widget _composer() => Padding(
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
          _card(
            radius: ChatLayout.noticeRadius,
            shadowColor: _colors.composerShadow,
            shadowOffset: ChatLayout.composerShadowOffset,
            shadowBlur: ChatLayout.composerShadowBlur,
            Padding(
              padding: ChatLayout.composerPadding,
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
                    child: TextField(
                      controller: _draft,
                      focusNode: _focus,
                      readOnly: _chat.awaitingStart,
                      minLines: 2,
                      maxLines: 5,
                      style: ChatTypography.input.copyWith(color: _colors.ink),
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
                            compact: true,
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
                            child: _chip(
                              _chat.choice.label,
                              dropdown: _managed,
                              onPressed:
                                  _managed &&
                                      !_chat.running &&
                                      !_chat.compacting
                                  ? _showSelector
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      if (_chat.running)
                        _iconButton(
                          onPressed: _chat.awaitingStart || _chat.stopping
                              ? null
                              : _chat.stop,
                          tooltip: 'Detener',
                          glyph: _ChatGlyph.stop,
                          background: _colors.ink,
                          foreground: _colors.background,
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
                            foreground: _dark
                                ? BrandColors.darkShell
                                : BrandColors.paper,
                          ),
                        ),
                    ],
                  ),
                  if (_chat.awaitingStart) const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
          Padding(
            padding: ChatLayout.captionPadding,
            child: Text(
              'Los agentes actúan con todos los permisos, sin pedir aprobación',
              style: ChatTypography.caption.copyWith(color: _colors.muted),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chip(
    String label, {
    VoidCallback? onPressed,
    bool dropdown = false,
  }) => Material(
    color: _colors.card,
    shape: RoundedRectangleBorder(
      borderRadius: ChatLayout.controlRadius,
      side: BorderSide(color: _colors.line),
    ),
    child: InkWell(
      onTap: onPressed,
      borderRadius: ChatLayout.controlRadius,
      hoverColor: _colors.selected,
      child: Container(
        constraints: const BoxConstraints(minHeight: ChatLayout.chipHeight),
        padding: ChatLayout.chipPadding,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ChatLayout.tightGap,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: dropdown ? 1 : null,
                  overflow: dropdown ? TextOverflow.ellipsis : null,
                  style: ChatTypography.chip.copyWith(color: _colors.ink),
                ),
              ),
              if (dropdown)
                Icon(
                  Icons.expand_more,
                  size: ChatLayout.iconSize,
                  color: _colors.muted,
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _card(
    Widget child, {
    required BorderRadius radius,
    required Color shadowColor,
    required Offset shadowOffset,
    required double shadowBlur,
  }) => DecoratedBox(
    decoration: BoxDecoration(
      color: _colors.card,
      border: Border.all(color: _colors.line),
      borderRadius: radius,
      boxShadow: [
        BoxShadow(
          color: shadowColor,
          offset: shadowOffset,
          blurRadius: shadowBlur,
        ),
      ],
    ),
    child: child,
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

enum _ChatGlyph {
  terminal('M5 7l5 5-5 5M12 18h7'),
  usage('M4 18a9 9 0 1 1 16 0M12 14l4-4'),
  attach(
    'M21 11l-9 9a5 5 0 0 1-7-7l9-9a3.5 3.5 0 0 1 5 5l-9 9a2 2 0 0 1-3-3l8-8',
  ),
  search('M10 18a8 8 0 1 1 0-16 8 8 0 0 1 0 16Zm5.5-2.5L22 22'),
  changes('M12 4v8M8 8h8M8 18h8'),
  add('M12 5v14M5 12h14'),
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
