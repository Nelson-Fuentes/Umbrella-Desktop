import 'package:material_ui/material_ui.dart';
import '../../../../../shared/widgets/icon_action.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/error_message.dart';
import '../../../../../shared/widgets/project_list_card.dart';
import '../../../application/services/project_config_controller.dart';
import '../../../domain/entities/known_project.dart';
import '../dialogs/remove_known_project_dialog.dart';

class KnownProjectsSection extends StatelessWidget {
  const KnownProjectsSection({
    super.key,
    required this.controller,
    required this.compact,
    required this.onSelect,
    this.onConfigure,
    this.onRemoved,
    this.search = '',
  });

  final ProjectConfigController controller;
  final bool compact;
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
      final projects = controller.projects.where(
        (project) => project.fullName.toLowerCase().contains(search),
      );
      return Padding(
        padding: compact ? const EdgeInsets.only(bottom: 14) : EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: compact ? 4 : 14,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Agregados',
                style: BrandTypography.workspaceLabel(
                  compact ? 12 : 16,
                  weight: 600,
                ),
              ),
            ),
            for (final project in projects)
              _KnownProjectTile(
                key: ValueKey(project.id),
                name: project.name,
                owner: project.owner,
                active: controller.activeProjectId == project.id,
                compact: compact,
                onSelect: controller.busy ? null : () => onSelect(project.id),
                onConfigure: controller.busy
                    ? null
                    : () => (onConfigure ?? onSelect)(project.id),
                showRemove: onRemoved != null,
                onRemove: controller.busy
                    ? null
                    : () => _confirmRemoval(context, project),
              ),
            if (controller.loadingProjects)
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando proyectos Umbrella',
                ),
              )
            else if (controller.projectsError case final message?)
              ErrorMessage(
                message: message,
                onRetry: controller.busy ? null : controller.load,
              )
            else if (controller.selectionError case final message?)
              ErrorMessage(message: message, onRetry: null)
            else if (projects.isEmpty)
              Text(
                search.isEmpty
                    ? 'Aún no tienes proyectos Umbrella agregados'
                    : 'Sin proyectos Umbrella para esta búsqueda',
                textAlign: compact ? TextAlign.start : TextAlign.center,
                style: BrandTypography.caption.copyWith(
                  color: context.brand.onSurfaceVariant,
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _KnownProjectTile extends StatelessWidget {
  const _KnownProjectTile({
    super.key,
    required this.name,
    required this.owner,
    required this.active,
    required this.compact,
    required this.onSelect,
    required this.onConfigure,
    required this.showRemove,
    required this.onRemove,
  });

  final String name;
  final String owner;
  final bool active;
  final bool compact;
  final VoidCallback? onSelect;
  final VoidCallback? onConfigure;
  final bool showRemove;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    if (!compact) return _card();
    final radius = BorderRadius.circular(8);
    return Material(
      color: active ? context.brand.primaryContainer : context.brand.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: active ? context.brand.primary : context.brand.outline,
        ),
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: radius),
        selected: active,
        onTap: onSelect,
        leading: active
            ? Icon(Icons.check, color: context.brand.primary, size: 18)
            : null,
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BrandTypography.workspaceLabel(13, weight: 600),
        ),
        subtitle: Text(
          owner,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BrandTypography.workspaceLabel(
            13,
            color: context.brand.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconAction(
              compact: true,
              label: 'Configurar',
              onPressed: onConfigure,
              icon: Icons.settings_outlined,
            ),
            if (showRemove)
              DestructiveAction(
                label: 'Quitar',
                onPressed: onRemove,
                icon: Icons.delete_outline,
              ),
          ],
        ),
      ),
    );
  }

  Widget _card() => ProjectListCard(
    tapKey: ValueKey('known-card-$name'),
    title: name,
    detail: active ? '$owner · Activo' : owner,
    active: active,
    onTap: onSelect,
    actions: [
      if (showRemove)
        DestructiveAction(
          label: 'Quitar de Umbrella',
          icon: Icons.delete_outline,
          onPressed: onRemove,
        ),
      ProjectListCardAction(
        tooltip: 'Configurar',
        icon: Icons.settings_outlined,
        onPressed: onConfigure,
        filled: true,
      ),
    ],
  );
}
