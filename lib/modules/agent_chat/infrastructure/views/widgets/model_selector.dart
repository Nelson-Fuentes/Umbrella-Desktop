import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../application/chat_controller.dart';

class ModelSelector extends StatefulWidget {
  const ModelSelector({
    super.key,
    required this.chat,
    required this.colors,
    required this.onSelected,
    this.maxHeight = ChatLayout.selectorMaxHeight,
  });

  final ChatController chat;
  final ChatColors colors;
  final ValueChanged<AgentChoice> onSelected;
  final double maxHeight;

  @override
  State<ModelSelector> createState() => _ModelSelectorState();
}

class _ModelSelectorState extends State<ModelSelector> {
  final _scroll = ScrollController();
  ChatController get chat => widget.chat;
  ChatColors get colors => widget.colors;
  ValueChanged<AgentChoice> get onSelected => widget.onSelected;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: colors.card,
    shape: RoundedRectangleBorder(
      borderRadius: ChatLayout.overlayRadius,
      side: BorderSide(color: colors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: ChatLayout.selectorWidth,
        maxHeight: widget.maxHeight,
      ),
      child: ListenableBuilder(
        listenable: chat,
        builder: (context, _) => Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: ListView(
            controller: _scroll,
            padding: ChatLayout.overlayPadding,
            shrinkWrap: true,
            children: [
              if (chat.discovering) const LinearProgressIndicator(),
              for (final agent in chat.agents) ...[
                SwitchListTile(
                  contentPadding: ChatLayout.selectorRowPadding,
                  visualDensity: VisualDensity.compact,
                  dense: true,
                  title: Text(
                    agent.name.toUpperCase(),
                    style: ChatTypography.section.copyWith(color: colors.muted),
                  ),
                  subtitle: Text(
                    switch (agent.status) {
                      'available' => agent.version ?? 'Disponible',
                      'not_installed' => 'No instalado',
                      'disabled' => 'Desactivado',
                      'incompatible' => 'Versión incompatible',
                      'timed_out' => 'Tiempo agotado al consultar',
                      'query_failed' => 'Error al consultar el agente',
                      _ => 'No disponible',
                    },
                    style: ChatTypography.caption.copyWith(color: colors.muted),
                  ),
                  value: agent.enabled,
                  onChanged: chat.discovering
                      ? null
                      : (enabled) => chat.setEnabled(agent, enabled),
                ),
                if (agent.id == 'antigravity' && agent.version != null)
                  Padding(
                    padding: ChatLayout.selectorRowPadding,
                    child: Text(
                      'Antigravity puede modificar archivos sin pedir aprobación.',
                      style: ChatTypography.caption.copyWith(color: colors.ink),
                    ),
                  ),
                if (agent.available) ...[
                  _model(agent, null),
                  for (final model in agent.models) _model(agent, model),
                  if (agent.freeModelEntry)
                    Padding(
                      padding: ChatLayout.selectorRowPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: ChatLayout.navGap,
                        children: [
                          ExcludeSemantics(
                            child: Text(
                              'Otro modelo',
                              style: ChatTypography.navigation.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          ),
                          Semantics(
                            label: 'Otro modelo',
                            child: SizedBox(
                              height: ChatLayout.selectorFieldHeight,
                              child: TextField(
                                key: ValueKey(agent.id),
                                style: ChatTypography.navigation.copyWith(
                                  color: colors.ink,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: true,
                                  fillColor: colors.background,
                                  constraints: const BoxConstraints(
                                    minHeight: ChatLayout.selectorFieldHeight,
                                  ),
                                  contentPadding: ChatLayout.selectorRowPadding,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: ChatLayout.controlRadius,
                                    borderSide: BorderSide(color: colors.line),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: ChatLayout.controlRadius,
                                    borderSide: BorderSide(
                                      color: colors.button,
                                    ),
                                  ),
                                ),
                                onSubmitted: (text) {
                                  final model = text.trim();
                                  if (model.isNotEmpty) {
                                    onSelected(AgentChoice(agent.id, model));
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (chat.choice.agent == agent.id &&
                    agent.efforts(chat.choice.model).isNotEmpty)
                  Padding(
                    padding: ChatLayout.selectorRowPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ESFUERZO',
                          style: ChatTypography.section.copyWith(
                            color: colors.muted,
                          ),
                        ),
                        Wrap(
                          spacing: ChatLayout.tightGap,
                          children: [
                            for (final level in agent.efforts(
                              chat.choice.model,
                            ))
                              ChoiceChip(
                                label: Text(
                                  effortName(level),
                                  style: ChatTypography.chip.copyWith(
                                    color: colors.ink,
                                  ),
                                ),
                                selected: chat.choice.effort == level,
                                selectedColor: colors.selected,
                                onSelected: (selected) => onSelected(
                                  AgentChoice(
                                    agent.id,
                                    chat.choice.model,
                                    selected ? level : null,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: ChatLayout.tightGap,
                  ),
                  child: Divider(
                    color: colors.line,
                    height: ChatLayout.lineWidth,
                  ),
                ),
              ],
              IconAction(
                label: 'Volver a detectar',
                icon: Icons.refresh,
                compact: true,
                foreground: colors.ink,
                onPressed: chat.discovering ? null : chat.refreshAgents,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _model(ChatAgent agent, String? model) {
    final selected =
        chat.choice.agent == agent.id && chat.choice.model == model;
    return Semantics(
      button: true,
      selected: selected,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? colors.selected : null,
          borderRadius: ChatLayout.controlRadius,
        ),
        child: InkWell(
          onTap: () => onSelected(AgentChoice(agent.id, model)),
          borderRadius: ChatLayout.controlRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: ChatLayout.navHeight),
            child: Padding(
              padding: ChatLayout.selectorRowPadding,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      model ?? 'Predeterminado',
                      style: ChatTypography.navigation.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check,
                      color: colors.ink,
                      size: ChatLayout.iconSize,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
