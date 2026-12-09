import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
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
    final (icon, label, tone) = switch (action.outcome) {
      'running' => (Icons.more_horiz, 'En curso', StatusTone.neutral),
      'denied' => (Icons.close, 'Denegada', StatusTone.error),
      'failed' => (Icons.error_outline, 'Fallida', StatusTone.error),
      _ => (Icons.check, 'Realizada', StatusTone.success),
    };
    final file = action.kind == 'file_change';
    return SurfaceCard(
      padding: ChatLayout.navPadding,
      child: Row(
        spacing: WorkspaceLayout.controlGap,
        children: [
          StatusChip(label: label, tone: tone, icon: icon),
          Expanded(
            child: Text(
              action.description,
              style: BrandTypography.code.copyWith(color: colors.ink),
            ),
          ),
          if (file)
            action.diff == null
                ? Text(
                    'Cambios no disponibles',
                    style: ChatTypography.caption.copyWith(color: colors.muted),
                  )
                : IconAction(
                    label: expanded ? 'Ocultar cambios' : 'Ver cambios',
                    icon: expanded
                        ? Icons.visibility_off_outlined
                        : Icons.difference_outlined,
                    compact: true,
                    borderless: true,
                    foreground: colors.ink,
                    onPressed: onToggleDiff,
                  ),
        ],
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
    child: SurfaceCard(
      padding: EdgeInsets.zero,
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
                  borderless: true,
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
                      style: BrandTypography.code.copyWith(
                        color: colors.ink,
                        height: 1.6,
                        backgroundColor: line.startsWith('+')
                            ? colors.successBackground
                            : line.startsWith('-')
                            ? colors.dangerBackground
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
