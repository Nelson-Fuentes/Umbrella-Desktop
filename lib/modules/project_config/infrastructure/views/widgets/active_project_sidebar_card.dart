import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../application/services/project_config_controller.dart';
import '../../../domain/enums/schema_compatibility_status.dart';

class ActiveProjectSidebarCard extends StatelessWidget {
  const ActiveProjectSidebarCard({
    super.key,
    required this.controller,
    required this.onAdd,
    required this.onSelect,
  });

  final ProjectConfigController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ChatLayout.navGap,
      children: [
        if ((controller.projectsError ?? controller.selectionError)
            case final message?)
          Text(
            message,
            style: BrandTypography.caption.copyWith(
              color: context.brand.onSurface,
            ),
          ),
        Row(
          spacing: ChatLayout.navGap,
          children: [
            Expanded(
              child: PopupMenuButton<String>(
                enabled: !controller.busy && controller.projects.isNotEmpty,
                tooltip: 'Cambiar de proyecto',
                borderRadius: WorkspaceLayout.actionRadius,
                position: PopupMenuPosition.under,
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
                onSelected: onSelect,
                itemBuilder: (_) => [
                  for (final project in controller.projects)
                    PopupMenuItem(
                      value: project.id,
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: project.id == controller.activeProjectId
                            ? const Icon(Icons.check, size: 18)
                            : null,
                        title: Text(
                          project.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: FutureBuilder<SchemaCompatibilityStatus?>(
                          future: controller.projectCompatibility(project.id),
                          builder: (context, snapshot) => Text(
                            snapshot.data ==
                                    SchemaCompatibilityStatus.unconfigured
                                ? '${project.owner} · sin configurar'
                                : project.owner,
                          ),
                        ),
                      ),
                    ),
                ],
                child: Ink(
                  padding: ChatLayout.navPadding,
                  decoration: BoxDecoration(
                    color: context.brand.surface,
                    border: Border.all(color: context.brand.outline),
                    borderRadius: WorkspaceLayout.actionRadius,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight:
                          WorkspaceLayout.rowMinHeight -
                          ChatLayout.navVerticalPadding * 2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Proyecto activo',
                                style: ChatTypography.shortcut.copyWith(
                                  color: context.brand.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                controller.loadingProjects
                                    ? 'Cargando proyectos…'
                                    : controller.activeProject?.title ??
                                          'Sin proyecto activo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ChatTypography.button,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.expand_more,
                          size: ChatLayout.iconSize,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!controller.readOnly)
              IconAction(
                label: 'Agregar proyecto',
                icon: Icons.add,
                compact: true,
                onPressed: controller.busy ? null : onAdd,
              ),
          ],
        ),
      ],
    ),
  );
}
