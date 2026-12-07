import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../application/chat_views.dart';

class AgentActionRow extends StatelessWidget {
  const AgentActionRow({
    super.key,
    required this.action,
    required this.colors,
    required this.expanded,
    required this.onToggleDiff,
  });
  final ChatAction action;
  final ChatColors colors;
  final bool expanded;
  final VoidCallback onToggleDiff;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (action.outcome) {
      'running' => (Icons.more_horiz, 'En curso'),
      'denied' => (Icons.close, 'Denegada'),
      'failed' => (Icons.error_outline, 'Fallida'),
      _ => (Icons.check, 'Realizada'),
    };
    final file = action.kind == 'file_change';
    final warning = action.outcome == 'denied' || action.outcome == 'failed';
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.line),
        borderRadius: ChatLayout.overlayRadius,
        color: colors.card,
      ),
      child: Padding(
        padding: ChatLayout.navPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: ChatLayout.gap,
              children: [
                Icon(
                  icon,
                  size: ChatLayout.iconSize,
                  color: warning ? colors.danger : colors.button,
                ),
                Expanded(
                  child: Text(
                    action.description,
                    style: ChatTypography.navigation.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                Text(
                  label,
                  style: ChatTypography.caption.copyWith(color: colors.muted),
                ),
              ],
            ),
            if (file)
              action.diff == null
                  ? Text(
                      'Cambios no disponibles',
                      style: ChatTypography.caption.copyWith(
                        color: colors.muted,
                      ),
                    )
                  : IconAction(
                      label: expanded ? 'Ocultar cambios' : 'Ver cambios',
                      icon: expanded
                          ? Icons.visibility_off_outlined
                          : Icons.difference_outlined,
                      compact: true,
                      foreground: colors.ink,
                      onPressed: onToggleDiff,
                    ),
          ],
        ),
      ),
    );
  }
}

class AgentDiff extends StatelessWidget {
  const AgentDiff({
    super.key,
    required this.action,
    required this.colors,
    required this.onClose,
  });
  final ChatAction action;
  final ChatColors colors;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.line),
        borderRadius: ChatLayout.overlayRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: ChatLayout.navPadding,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    action.description,
                    style: ChatTypography.emphasized.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                IconAction(
                  compact: true,
                  label: 'Cerrar cambios',
                  onPressed: onClose,
                  icon: Icons.close,
                ),
              ],
            ),
          ),
          Divider(height: ChatLayout.lineWidth, color: colors.line),
          Padding(
            padding: ChatLayout.navPadding,
            child: SelectableText.rich(
              TextSpan(
                children: [
                  for (final (index, line) in action.diff!.split('\n').indexed)
                    TextSpan(
                      text: '${index == 0 ? '' : '\n'}$line',
                      style: ChatTypography.navigation.copyWith(
                        color: colors.ink,
                        height: 1.8,
                        backgroundColor: line.startsWith('+')
                            ? colors.selected
                            : line.startsWith('-')
                            ? colors.warning
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
