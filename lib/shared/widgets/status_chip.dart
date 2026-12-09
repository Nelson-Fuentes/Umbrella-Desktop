import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';

enum StatusTone { neutral, success, warning, error }

extension StatusToneColors on StatusTone {
  (Color, Color) colors(ChatColors palette) => switch (this) {
    StatusTone.neutral => (palette.muted, palette.soft),
    StatusTone.success => (palette.success, palette.successBackground),
    StatusTone.warning => (palette.warningInk, palette.warning),
    StatusTone.error => (palette.danger, palette.dangerBackground),
  };
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (ink, background) = tone.colors(context.palette);
    return Container(
      padding: WorkspaceLayout.statusPadding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: WorkspaceLayout.statusRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: WorkspaceLayout.gap,
        children: [
          if (icon != null) Icon(icon, size: ChatLayout.iconSize, color: ink),
          Flexible(
            child: Text(
              label,
              style: BrandTypography.chip.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
