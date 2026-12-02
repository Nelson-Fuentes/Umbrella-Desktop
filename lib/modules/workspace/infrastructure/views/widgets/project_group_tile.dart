import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/project_group.dart';
import 'project_tile.dart';
import 'workspace_icon.dart';

class ProjectGroupTile extends StatefulWidget {
  const ProjectGroupTile({
    super.key,
    required this.group,
    required this.filtering,
    required this.selectedId,
    required this.onProject,
  });

  final ProjectGroup group;
  final bool filtering;
  final String? selectedId;
  final ValueChanged<String> onProject;

  @override
  State<ProjectGroupTile> createState() => _ProjectGroupTileState();
}

class _ProjectGroupTileState extends State<ProjectGroupTile> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final ungrouped = widget.group.ungrouped;
    final expanded = ungrouped || widget.filtering || _open;
    final title = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        spacing: 6,
        children: [
          if (!ungrouped)
            RotatedBox(
              quarterTurns: expanded ? 0 : 3,
              child: const WorkspaceIcon(
                WorkspaceGlyph.chevron,
                size: 13,
                color: BrandColors.mutedText,
              ),
            ),
          Expanded(
            child: Text(
              widget.group.name.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: BrandTypography.workspaceLabel(
                12,
                weight: 600,
                color: ungrouped
                    ? BrandColors.disabledText
                    : BrandColors.mutedText,
              ).copyWith(letterSpacing: .4),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ungrouped || widget.filtering)
          title
        else
          Semantics(
            button: true,
            label: widget.group.name,
            expanded: expanded,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: ExcludeSemantics(child: title),
            ),
          ),
        if (expanded)
          for (final project in widget.group.projects)
            ProjectTile(
              key: ValueKey(project.id),
              project: project,
              selected: project.id == widget.selectedId,
              onSelect: () => widget.onProject(project.id),
            ),
      ],
    );
  }
}
