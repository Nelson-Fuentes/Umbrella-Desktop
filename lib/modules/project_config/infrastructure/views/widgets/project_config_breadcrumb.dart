import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/typography.dart';

class ProjectConfigBreadcrumb extends StatelessWidget {
  const ProjectConfigBreadcrumb({super.key, this.projectName});

  final String? projectName;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      if (projectName case final name?) ...[
        Text('Proyecto: $name', style: BrandTypography.workspaceLabel(14)),
        const Text('›'),
      ],
      Text(
        'Configuración',
        style: BrandTypography.workspaceLabel(14, weight: 600),
      ),
    ],
  );
}
