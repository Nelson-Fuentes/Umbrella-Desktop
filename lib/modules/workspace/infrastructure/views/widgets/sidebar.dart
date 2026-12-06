import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/brand_lockup.dart';
import '../../../domain/entities/project_group.dart';
import 'project_group_tile.dart';
import 'workspace_icon.dart';

class SidebarProjectNavigation extends InheritedWidget {
  const SidebarProjectNavigation({
    super.key,
    required this.activeProject,
    required this.onHome,
    required super.child,
  });

  final Widget activeProject;
  final VoidCallback onHome;

  static SidebarProjectNavigation of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SidebarProjectNavigation>()!;

  @override
  bool updateShouldNotify(SidebarProjectNavigation oldWidget) =>
      activeProject != oldWidget.activeProject || onHome != oldWidget.onHome;
}

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.groups,
    required this.loading,
    required this.footer,
    required this.onProjects,
    this.error,
    this.addedProjects,
  });

  final List<ProjectGroup> groups;
  final bool loading;
  final Widget footer;
  final VoidCallback onProjects;
  final Widget? error;
  final Widget? addedProjects;

  @override
  Widget build(BuildContext context) {
    final navigation = SidebarProjectNavigation.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: context.brand.surface),
      child: Padding(
        padding: ChatLayout.sidebarPadding,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 4, 10, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: BrandLockup(compact: true),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: context.brand.outlineVariant),
                  ),
                ),
                padding: const EdgeInsets.only(bottom: 6),
                margin: const EdgeInsets.only(bottom: 8),
                child: Column(
                  spacing: 1,
                  children: [
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.home_outlined, size: 19),
                      title: Text(
                        'Inicio',
                        style: BrandTypography.workspaceLabel(13, weight: 500),
                      ),
                      onTap: navigation.onHome,
                    ),
                    _ProjectsNavigationItem(onTap: onProjects),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: navigation.activeProject,
                    ),
                    ?addedProjects,
                    if (loading)
                      const _SidebarSkeleton()
                    else if (error case final error?)
                      error
                    else
                      for (final group in groups)
                        Padding(
                          key: ValueKey(group.id),
                          padding: const EdgeInsets.only(bottom: 14),
                          child: ProjectGroupTile(group: group),
                        ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: context.brand.outlineVariant),
                  ),
                ),
                child: footer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectsNavigationItem extends StatelessWidget {
  const _ProjectsNavigationItem({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    hoverColor: context.brand.surfaceContainerHighest,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        spacing: 10,
        children: [
          WorkspaceIcon(
            WorkspaceGlyph.folder,
            size: 17,
            color: context.brand.onSurface,
          ),
          Expanded(
            child: Text(
              'Proyectos',
              style: BrandTypography.workspaceLabel(13, weight: 500),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.brand.primaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                'BETA',
                style: BrandTypography.workspaceLabel(
                  10,
                  weight: 700,
                  color: context.brand.onSurfaceVariant,
                ).copyWith(letterSpacing: .4),
              ),
            ),
          ),
        ],
      ),
    ),
  );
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
                color: context.brand.primaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    ),
  );
}
