import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/brand_lockup.dart';
import '../../../domain/entities/project_group.dart';
import 'project_group_tile.dart';
import 'workspace_icon.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.groups,
    required this.loading,
    required this.filtering,
    required this.selectedId,
    required this.footer,
    required this.onSearch,
    required this.onProjects,
    required this.onProject,
    this.onCreateProject,
    this.error,
  });

  final List<ProjectGroup> groups;
  final bool loading;
  final bool filtering;
  final String? selectedId;
  final Widget footer;
  final VoidCallback onSearch;
  final VoidCallback onProjects;
  final ValueChanged<String> onProject;
  final VoidCallback? onCreateProject;
  final Widget? error;

  static const _border = BorderSide(color: BrandColors.workspaceDivider);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: BrandColors.workspaceSurface,
      border: Border(right: _border),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(10, 8, 10, 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLockup(compact: true),
              ),
            ),
            Container(
              decoration: const BoxDecoration(border: Border(bottom: _border)),
              padding: const EdgeInsets.only(bottom: 10),
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                spacing: 1,
                children: [
                  _NavigationItem(
                    'Nuevo proyecto',
                    WorkspaceGlyph.add,
                    onTap: onCreateProject,
                  ),
                  _NavigationItem(
                    'Buscar',
                    WorkspaceGlyph.search,
                    onTap: onSearch,
                  ),
                  _NavigationItem(
                    'Proyectos',
                    WorkspaceGlyph.folder,
                    onTap: onProjects,
                    beta: true,
                  ),
                  const _NavigationItem('Artefactos', WorkspaceGlyph.grid),
                  const _NavigationItem('Plugins', WorkspaceGlyph.wrench),
                  const _NavigationItem('Más', WorkspaceGlyph.more),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                children: [
                  if (loading)
                    const _SidebarSkeleton()
                  else if (error case final error?)
                    error
                  else if (filtering && groups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        'Sin resultados',
                        style: BrandTypography.workspaceLabel(
                          13.5,
                          color: BrandColors.mutedText,
                        ),
                      ),
                    )
                  else
                    for (final group in groups)
                      Padding(
                        key: ValueKey(group.id),
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ProjectGroupTile(
                          group: group,
                          filtering: filtering,
                          selectedId: selectedId,
                          onProject: onProject,
                        ),
                      ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(border: Border(top: _border)),
              child: footer,
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavigationItem extends StatefulWidget {
  const _NavigationItem(
    this.label,
    this.glyph, {
    this.onTap,
    this.beta = false,
  });

  final String label;
  final WorkspaceGlyph glyph;
  final VoidCallback? onTap;
  final bool beta;

  @override
  State<_NavigationItem> createState() => _NavigationItemState();
}

class _NavigationItemState extends State<_NavigationItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(8),
      hoverColor: BrandColors.workspaceHover,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          spacing: 10,
          children: [
            WorkspaceIcon(widget.glyph, size: 17, color: BrandColors.text),
            Expanded(
              child: Text(
                widget.label,
                style: BrandTypography.workspaceLabel(14, weight: 500),
              ),
            ),
            if (widget.beta)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: BrandColors.workspaceSelected,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    'BETA',
                    style: BrandTypography.workspaceLabel(
                      10,
                      weight: 700,
                      color: BrandColors.mutedText,
                    ).copyWith(letterSpacing: .4),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return widget.onTap != null
        ? item
        : Tooltip(
            message: 'Próximamente',
            child: Semantics(
              button: true,
              enabled: false,
              child: MouseRegion(
                cursor: SystemMouseCursors.forbidden,
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: Ink(
                  decoration: BoxDecoration(
                    color: _hovered ? BrandColors.workspaceHover : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: item,
                ),
              ),
            ),
          );
  }
}

class _SidebarSkeleton extends StatelessWidget {
  const _SidebarSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Cargando proyectos',
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          for (final width in [100.0, 142.0, 160.0, 125.0])
            Container(
              width: width,
              height: 12,
              decoration: BoxDecoration(
                color: BrandColors.workspaceSelected,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    ),
  );
}
