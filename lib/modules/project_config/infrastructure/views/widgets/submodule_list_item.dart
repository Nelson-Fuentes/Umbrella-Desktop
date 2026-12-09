import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_row.dart';
import '../../../domain/entities/project_configuration.dart';

class SubmoduleListItem extends StatelessWidget {
  const SubmoduleListItem({
    super.key,
    required this.submodule,
    this.isVault = false,
    this.onUseAsVault,
  });

  final RecognizedSubmodule submodule;
  final bool isVault;
  final VoidCallback? onUseAsVault;

  @override
  Widget build(BuildContext context) => SurfaceRow(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const Icon(Icons.account_tree_outlined, size: 18),
                Flexible(
                  child: Text(
                    submodule.name,
                    style: BrandTypography.sectionTitle,
                  ),
                ),
              ],
            ),
            Text('Ruta: ${submodule.path}', style: BrandTypography.caption),
            if (submodule.url case final url?)
              SelectableText(url, style: BrandTypography.caption),
          ],
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            StatusChip(
              label: isVault
                  ? 'Base de conocimiento del proyecto'
                  : 'Detectado automáticamente',
            ),
            if (onUseAsVault != null)
              IconAction(
                label: 'Usar como base de conocimiento',
                icon: Icons.menu_book_outlined,
                onPressed: onUseAsVault,
              ),
          ],
        ),
      ],
    ),
  );
}
