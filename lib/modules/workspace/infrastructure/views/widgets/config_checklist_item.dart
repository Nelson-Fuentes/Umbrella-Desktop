import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/config_item.dart';
import 'workspace_icon.dart';

class ConfigChecklistItem extends StatelessWidget {
  const ConfigChecklistItem({super.key, required this.item});

  final ConfigItem item;

  @override
  Widget build(BuildContext context) {
    final color = item.present ? BrandColors.primary : BrandColors.accent;
    final label = item.present ? 'Ya presente' : 'Se aplicará ahora';
    final glyph = item.present ? WorkspaceGlyph.check : WorkspaceGlyph.add;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '${item.key}, $label',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: BrandColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                item.key,
                style: BrandTypography.workspaceLabel(13, weight: 600),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  border: Border.all(color: color.withValues(alpha: .26)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      WorkspaceIcon(glyph, size: 12, color: color),
                      Text(
                        label,
                        style: BrandTypography.workspaceLabel(
                          12,
                          weight: 600,
                          color: item.present
                              ? BrandColors.primary
                              : BrandColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
