import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/project.dart';

class ProjectTile extends StatelessWidget {
  const ProjectTile({super.key, required this.project});

  final Project project;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(30, 6, 12, 6),
    child: Text(
      project.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: BrandTypography.workspaceLabel(
        13.5,
        weight: 400,
        color: BrandColors.projectText,
      ),
    ),
  );
}
