import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/error_message.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/project_list_card.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../application/services/project_config_controller.dart';
import '../../../domain/entities/known_project.dart';
import '../dialogs/remove_known_project_dialog.dart';

class KnownProjectsSection extends StatelessWidget {
  const KnownProjectsSection({
    super.key,
    required this.controller,
    required this.onSelect,
    this.onConfigure,
    this.onRemoved,
    this.search = '',
  });

  final ProjectConfigController controller;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onConfigure;
  final ValueChanged<bool>? onRemoved;
  final String search;

  Future<void> _confirmRemoval(
    BuildContext context,
    KnownProject project,
  ) async {
    var wasActive = false;
    final removed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => RemoveKnownProjectDialog(
        projectName: project.fullName,
        onConfirm: () {
          wasActive = controller.activeProjectId == project.id;
          return controller.removeProject(project.id);
        },
      ),
    );
    if (context.mounted && removed == true) onRemoved?.call(wasActive);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final query = search.toLowerCase();
      final projects = controller.projects
          .where(
            (project) =>
                project.title.toLowerCase().contains(query) ||
                project.fullName.toLowerCase().contains(query),
          )
          .toList();
      final section = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.sectionGap,
        children: [
          Semantics(
            header: true,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Agregados',
                  style: BrandTypography.sectionTitle.copyWith(
                    color: context.brand.onSurface,
                  ),
                ),
                StatusChip(label: '${projects.length}'),
              ],
            ),
          ),
          if (projects.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final project in projects)
                  _KnownProjectTile(
                    key: ValueKey(project.id),
                    name: project.name,
                    title: project.title,
                    owner: project.owner,
                    active: controller.activeProjectId == project.id,
                    onSelect: controller.busy
                        ? null
                        : () => onSelect(project.id),
                    onConfigure: controller.busy
                        ? null
                        : () => (onConfigure ?? onSelect)(project.id),
                    showRemove: onRemoved != null,
                    onRemove: controller.busy
                        ? null
                        : () => _confirmRemoval(context, project),
                  ),
              ],
            ),
          if (controller.loadingProjects)
            const StateCard.loading(title: 'Cargando proyectos Umbrella')
          else if (controller.projectsError case final message?)
            ErrorMessage(
              message: message,
              onRetry: controller.busy ? null : controller.load,
            )
          else if (controller.selectionError case final message?)
            ErrorMessage(message: message, onRetry: null)
          else if (projects.isEmpty)
            StateCard.empty(
              title: search.isEmpty
                  ? 'Aún no tienes proyectos Umbrella agregados'
                  : 'Sin proyectos Umbrella para esta búsqueda',
            ),
        ],
      );
      return SurfaceCard(child: section);
    },
  );
}

class _KnownProjectTile extends StatelessWidget {
  const _KnownProjectTile({
    super.key,
    required this.name,
    required this.title,
    required this.owner,
    required this.active,
    required this.onSelect,
    required this.onConfigure,
    required this.showRemove,
    required this.onRemove,
  });

  final String name;
  final String title;
  final String owner;
  final bool active;
  final VoidCallback? onSelect;
  final VoidCallback? onConfigure;
  final bool showRemove;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => ProjectListCard(
    tapKey: ValueKey('known-card-$name'),
    title: title,
    detail: owner,
    inline: true,
    active: active,
    onTap: onSelect,
    actions: [
      if (showRemove)
        IconAction(
          label: 'Quitar de Umbrella',
          icon: Icons.delete_outline,
          onPressed: onRemove,
          foreground: context.brand.error,
        ),
      ProjectListCardAction(
        tooltip: 'Configurar',
        icon: Icons.settings_outlined,
        onPressed: onConfigure,
      ),
    ],
  );
}
