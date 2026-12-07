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
    required this.onConfig,
    required this.configSelected,
    required this.onSelect,
    this.onChat,
    this.onOverview,
  });

  final ProjectConfigController controller;
  final VoidCallback onAdd;
  final VoidCallback onConfig;
  final bool configSelected;
  final ValueChanged<String> onSelect;
  final VoidCallback? onChat;
  final VoidCallback? onOverview;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(
            'Proyecto activo',
            style: BrandTypography.chip.copyWith(color: context.brand.primary),
          ),
          if ((controller.projectsError ?? controller.selectionError)
              case final message?)
            Text(
              message,
              style: BrandTypography.caption.copyWith(
                color: context.brand.onSurface,
              ),
            ),
          PopupMenuButton<String>(
            enabled: !controller.busy,
            tooltip: 'Cambiar de proyecto',
            position: PopupMenuPosition.under,
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
            onSelected: (id) {
              if (id.isEmpty) {
                onAdd();
                return;
              }
              onSelect(id);
            },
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
                    title: Text(project.name, overflow: TextOverflow.ellipsis),
                    subtitle: FutureBuilder<SchemaCompatibilityStatus?>(
                      future: controller.projectCompatibility(project.id),
                      builder: (context, snapshot) => Text(
                        snapshot.data == SchemaCompatibilityStatus.unconfigured
                            ? '${project.owner} · sin configurar'
                            : project.owner,
                      ),
                    ),
                  ),
                ),
              if (!controller.readOnly)
                const PopupMenuItem(
                  value: '',
                  child: Text('+ Agregar proyecto'),
                ),
            ],
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.brand.surface,
                border: Border.all(color: context.brand.outline),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.loadingProjects
                            ? 'Cargando proyectos…'
                            : controller.activeProject?.name ??
                                  'Sin proyecto activo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.expand_more, size: 18),
                  ],
                ),
              ),
            ),
          ),
          if (onOverview != null && controller.activeProjectId != null)
            ListTile(
              dense: true,
              leading: const Icon(Icons.dashboard_outlined, size: 18),
              title: const Text('Vista general'),
              onTap: onOverview,
            ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: ListTile(
              dense: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              selected: configSelected,
              selectedTileColor: context.brand.primaryContainer,
              leading: const Icon(Icons.settings_outlined, size: 18),
              title: const Text('Configuración del proyecto'),
              onTap: onConfig,
            ),
          ),
          if (onChat != null && controller.activeProjectId != null)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.chat_bubble_outline, size: 18),
                title: const Text('Abrir chat'),
                onTap: onChat,
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: IconAction(
              label: 'Agregar proyecto',
              icon: Icons.add,
              compact: true,
              onPressed: controller.busy || controller.readOnly ? null : onAdd,
            ),
          ),
        ],
      ),
    ),
  );
}
