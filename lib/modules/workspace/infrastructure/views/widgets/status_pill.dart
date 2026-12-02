import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import 'workspace_icon.dart';

enum ProjectPillStatus { added, unavailable }

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    this.status = ProjectPillStatus.unavailable,
  });

  final ProjectPillStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, glyph, color) = switch (status) {
      ProjectPillStatus.added => (
        'Agregado',
        WorkspaceGlyph.check,
        BrandColors.primary,
      ),
      ProjectPillStatus.unavailable => (
        'No disponible',
        WorkspaceGlyph.alertCircle,
        BrandColors.accent,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            WorkspaceIcon(glyph, size: 11, color: color),
            Text(
              label,
              semanticsLabel: 'Estado del proyecto: $label',
              style: BrandTypography.workspaceLabel(
                12,
                weight: 600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
