import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../application/chat_controller.dart';

enum _Submenu {
  agent('Agente'),
  effort('Esfuerzo'),
  more('Más modelos');

  const _Submenu(this.label);

  final String label;
}

class ModelSelector extends StatefulWidget {
  const ModelSelector({
    super.key,
    required this.chat,
    required this.colors,
    required this.onSelected,
    required this.onClose,
    required this.flyout,
    this.maxHeight = ChatLayout.selectorMaxHeight,
  });

  final ChatController chat;
  final ChatColors colors;
  final ValueChanged<AgentChoice> onSelected;
  final VoidCallback onClose;
  final bool flyout;
  final double maxHeight;

  @override
  State<ModelSelector> createState() => _ModelSelectorState();
}

class _ModelSelectorState extends State<ModelSelector> {
  _Submenu? _submenu;
  String? _browsingAgent;
  final _submenuFocus = FocusScopeNode();
  final _triggerFocus = {for (final menu in _Submenu.values) menu: FocusNode()};

  ChatController get chat => widget.chat;
  AgentChoice get choice => chat.choice;
  String get _agentId => _browsingAgent ?? choice.agent;

  @override
  void dispose() {
    _submenuFocus.dispose();
    for (final focus in _triggerFocus.values) {
      focus.dispose();
    }
    super.dispose();
  }

  void _open(_Submenu menu) {
    if (_submenu == menu) {
      _back();
      return;
    }
    setState(() => _submenu = menu);
    _submenuFocus.requestFocus();
  }

  void _back() {
    final menu = _submenu;
    setState(() => _submenu = null);
    if (menu != null) _triggerFocus[menu]!.requestFocus();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () {
        if (_submenu != null) {
          _back();
        } else {
          widget.onClose();
        }
      },
    },
    child: Focus(
      autofocus: true,
      skipTraversal: true,
      child: ListenableBuilder(
        listenable: chat,
        builder: (context, _) {
          final agent = chat.agents.where((a) => a.id == _agentId).firstOrNull;
          final models = agent?.available == true
              ? agent!.models
              : const <String>[];
          final selectedModel = choice.agent == _agentId ? choice.model : null;
          final primary = {...models.take(4), ?selectedModel};
          final remaining = models.where((model) => !primary.contains(model));
          final efforts = agent?.available == true && choice.agent == _agentId
              ? agent!.efforts(choice.model)
              : const <String>[];
          final root = _surface(
            width: ChatLayout.selectorWidth,
            children: [
              _caption(agentName(_agentId)),
              if (chat.discovering)
                const StateCard.loading(
                  title: 'Detectando agentes…',
                  compact: true,
                ),
              if (agent?.available == true) ...[
                _model(agent!, null),
                for (final model in primary) _model(agent, model),
              ],
              const Divider(),
              _trigger(_Submenu.agent),
              _trigger(
                _Submenu.effort,
                enabled: efforts.isNotEmpty,
                value: efforts.isEmpty
                    ? null
                    : choice.effort == null
                    ? 'Predeterminado'
                    : effortName(choice.effort!),
              ),
              _trigger(
                _Submenu.more,
                enabled:
                    (agent?.available == true && agent!.freeModelEntry) ||
                    remaining.isNotEmpty,
              ),
            ],
          );
          final menu = _submenu;
          if (menu == null) return root;
          final submenu = FocusScope(
            node: _submenuFocus,
            child: _surface(
              width: widget.flyout
                  ? ChatLayout.selectorSubmenuWidth
                  : ChatLayout.selectorWidth,
              children: [
                if (!widget.flyout)
                  _option(
                    'Volver a Modelo',
                    onTap: _back,
                    icon: Icons.arrow_back,
                  ),
                _caption(menu.label),
                ...switch (menu) {
                  _Submenu.agent => _agents(),
                  _Submenu.effort => [
                    for (final level in efforts)
                      _option(
                        effortName(level),
                        selected: choice.effort == level,
                        onTap: () => widget.onSelected(
                          AgentChoice(
                            choice.agent,
                            choice.model,
                            choice.effort == level ? null : level,
                          ),
                        ),
                      ),
                  ],
                  _Submenu.more => [
                    if (agent?.available == true) ...[
                      for (final model in remaining) _model(agent!, model),
                      if (agent!.freeModelEntry) _customModel(agent),
                    ],
                  ],
                },
              ],
            ),
          );
          if (!widget.flyout) return submenu;
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: ChatLayout.gap,
            children: [submenu, root],
          );
        },
      ),
    ),
  );

  Widget _surface({required double width, required List<Widget> children}) =>
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width,
          maxHeight: widget.maxHeight,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: WorkspaceLayout.cardRadius,
            boxShadow: [WorkspaceLayout.cardShadow],
          ),
          child: SurfaceCard(
            padding: ChatLayout.overlayPadding,
            child: ListView(
              primary: false,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: children,
            ),
          ),
        ),
      );

  Widget _caption(String label) => Padding(
    padding: ChatLayout.selectorRowPadding,
    child: Text(
      label,
      style: ChatTypography.caption.copyWith(color: widget.colors.muted),
    ),
  );

  Widget _trigger(_Submenu menu, {bool enabled = true, String? value}) =>
      Semantics(
        expanded: _submenu == menu,
        child: _option(
          menu.label,
          value: value,
          focusNode: _triggerFocus[menu],
          icon: widget.flyout ? Icons.chevron_left : Icons.chevron_right,
          onTap: enabled ? () => _open(menu) : null,
        ),
      );

  List<Widget> _agents() => [
    for (final agent in chat.agents) ...[
      _agentRow(agent),
      if (_agentNotice(agent) case final notice?)
        Padding(
          padding: const EdgeInsets.only(
            left: 10,
            right: 10,
            bottom: ChatLayout.tightGap,
          ),
          child: notice,
        ),
      if (agent.id == 'antigravity' && agent.version != null)
        Tooltip(
          message: 'Antigravity puede modificar archivos sin pedir aprobación.',
          child: Padding(
            padding: ChatLayout.selectorRowPadding,
            child: Row(
              spacing: ChatLayout.tightGap,
              children: [
                Icon(Icons.info_outline, size: 14, color: widget.colors.muted),
                Expanded(
                  child: Text(
                    'Antigravity puede modificar archivos sin pedir aprobación.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ChatTypography.caption.copyWith(
                      color: widget.colors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
    const Divider(),
    Align(
      alignment: Alignment.centerLeft,
      child: IconAction(
        compact: true,
        borderless: true,
        label: 'Volver a detectar',
        icon: Icons.refresh,
        foreground: widget.colors.muted,
        onPressed: chat.discovering ? null : chat.refreshAgents,
      ),
    ),
  ];

  Widget? _agentNotice(ChatAgent agent) => switch (agent.status) {
    'timed_out' => const Notice(
      title: 'Tiempo agotado al consultar',
      compact: true,
    ),
    'query_failed' => const Notice(
      title: 'Error al consultar el agente',
      compact: true,
    ),
    'incompatible' => const Notice(
      title: 'Versión incompatible',
      compact: true,
      tone: StatusTone.warning,
    ),
    _ => null,
  };

  Widget _agentRow(ChatAgent agent) {
    final selected = agent.id == _agentId;
    final note = switch (agent.status) {
      'available' => agent.version,
      'not_installed' => 'No instalado',
      'disabled' => 'Desactivado',
      'incompatible' || 'timed_out' || 'query_failed' => null,
      _ => 'No disponible',
    };
    return Semantics(
      selected: selected,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? widget.colors.selected : null,
          borderRadius: ChatLayout.controlRadius,
        ),
        child: InkWell(
          onTap: agent.available
              ? () {
                  _browsingAgent = agent.id;
                  _back();
                }
              : null,
          focusColor: widget.colors.selected,
          borderRadius: ChatLayout.controlRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: ChatLayout.navHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: Row(
                spacing: ChatLayout.gap,
                children: [
                  Expanded(
                    child: Text(
                      agent.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ChatTypography.navigation.copyWith(
                        color: agent.available
                            ? widget.colors.ink
                            : widget.colors.muted,
                      ),
                    ),
                  ),
                  if (note != null)
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ChatTypography.caption.copyWith(
                        color: widget.colors.muted,
                      ),
                    ),
                  if (selected)
                    Icon(
                      Icons.check,
                      size: ChatLayout.iconSize,
                      color: widget.colors.button,
                    ),
                  IconAction(
                    compact: true,
                    borderless: true,
                    label: agent.enabled
                        ? 'Deshabilitar ${agent.name}'
                        : 'Habilitar ${agent.name}',
                    icon: agent.enabled
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    foreground: widget.colors.muted,
                    onPressed: chat.discovering
                        ? null
                        : () => chat.setEnabled(agent, !agent.enabled),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _customModel(ChatAgent agent) => Padding(
    padding: ChatLayout.selectorRowPadding,
    child: TextField(
      key: ValueKey(agent.id),
      decoration: const InputDecoration(labelText: 'Otro modelo'),
      onSubmitted: (text) {
        final model = text.trim();
        if (model.isNotEmpty) widget.onSelected(AgentChoice(agent.id, model));
      },
    ),
  );

  Widget _model(ChatAgent agent, String? model) => _option(
    model ?? 'Predeterminado',
    selected: choice.agent == agent.id && choice.model == model,
    onTap: () => widget.onSelected(AgentChoice(agent.id, model)),
  );

  Widget _option(
    String label, {
    required VoidCallback? onTap,
    bool? selected,
    IconData? icon,
    String? value,
    FocusNode? focusNode,
  }) => Semantics(
    selected: selected,
    child: Ink(
      decoration: BoxDecoration(
        color: selected == true ? widget.colors.selected : null,
        borderRadius: ChatLayout.controlRadius,
      ),
      child: InkWell(
        onTap: onTap,
        focusNode: focusNode,
        focusColor: widget.colors.selected,
        borderRadius: ChatLayout.controlRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ChatLayout.navHeight),
          child: Padding(
            padding: ChatLayout.selectorRowPadding,
            child: Row(
              spacing: ChatLayout.gap,
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ChatTypography.navigation.copyWith(
                      color: onTap == null
                          ? widget.colors.muted
                          : widget.colors.ink,
                    ),
                  ),
                ),
                if (value != null) StatusChip(label: value),
                if (selected == true || icon != null)
                  Icon(
                    selected == true ? Icons.check : icon,
                    size: ChatLayout.iconSize,
                    color: widget.colors.button,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
