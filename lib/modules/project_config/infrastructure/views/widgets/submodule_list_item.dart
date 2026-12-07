import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../domain/entities/project_configuration.dart';
import 'config_pill.dart';
import 'project_config_card.dart';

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
  Widget build(BuildContext context) => ProjectConfigCard(
    child: Padding(
      padding: const EdgeInsets.all(16),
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
              Text(submodule.name, style: BrandTypography.sectionTitle),
              Text('Ruta: ${submodule.path}', style: BrandTypography.caption),
              if (submodule.url case final url?)
                SelectableText(url, style: BrandTypography.caption),
            ],
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              ConfigPill.muted(
                isVault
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
    ),
  );
}
