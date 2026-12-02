import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/project.dart';

class ProjectTile extends StatefulWidget {
  const ProjectTile({
    super.key,
    required this.project,
    required this.selected,
    required this.onSelect,
  });

  final Project project;
  final bool selected;
  final VoidCallback onSelect;

  @override
  State<ProjectTile> createState() => _ProjectTileState();
}

class _ProjectTileState extends State<ProjectTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    final selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? BrandColors.workspaceSelected : null,
          borderRadius: radius,
        ),
        child: InkWell(
          borderRadius: radius,
          hoverColor: selected
              ? BrandColors.workspaceSelected
              : BrandColors.workspaceHover,
          onTap: widget.onSelect,
          onHover: (hovered) => setState(() => _hovered = hovered),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(30, 6, 12, 6),
            child: Text(
              widget.project.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BrandTypography.workspaceLabel(
                13.5,
                weight: selected ? 600 : 400,
                color: selected || _hovered
                    ? BrandColors.text
                    : BrandColors.projectText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
