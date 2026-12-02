import '../../../../src/rust/api/workspace.dart' as wire;
import '../../domain/entities/config_item.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/enums/availability.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';

abstract final class ProjectMapper {
  static Project project(wire.ProjectView view) {
    final addedAt = view.addedAt;

    return Project(
      view.nodeId,
      view.title,
      view.description,
      DateTime.parse(view.lastActivity),
      switch (view.status) {
        'pendiente_de_agregar' => ProjectStatus.pendienteDeAgregar,
        'agregado' => ProjectStatus.agregado,
        _ => throw FormatException('Estado de proyecto desconocido', view.status),
      },
      owner: view.owner,
      number: view.number,
      visibility: switch (view.visibility) {
        'publico' => ProjectVisibility.publico,
        'privado' => ProjectVisibility.privado,
        _ => throw FormatException(
          'Visibilidad de proyecto desconocida',
          view.visibility,
        ),
      },
      htmlUrl: view.htmlUrl,
      availability: switch (view.availability) {
        'disponible' => Availability.disponible,
        'no_disponible' => Availability.noDisponible,
        _ => throw FormatException(
          'Disponibilidad de proyecto desconocida',
          view.availability,
        ),
      },
      addedAt: addedAt == null ? null : DateTime.parse(addedAt),
    );
  }

  static ProjectGroup group(wire.ProjectGroupView view) => ProjectGroup(
    view.id,
    view.name,
    List.unmodifiable(view.projects.map(project)),
    ungrouped: view.id == 'ungrouped',
  );

  static ProjectPage page(wire.ProjectPageView view) => (
    items: List<Project>.unmodifiable(view.items.map(project)),
    nextCursor: view.nextCursor,
    hasMore: view.hasMore,
  );

  static ConfigItem configItem(wire.ConfigItemView view) => ConfigItem(
    switch (view.kind) {
      'estado' => ConfigItemKind.estado,
      'etiqueta' => ConfigItemKind.etiqueta,
      'campo_estimate' => ConfigItemKind.campoEstimate,
      'campo_impact_score' => ConfigItemKind.campoImpactScore,
      'iteracion' => ConfigItemKind.iteracion,
      'prioridad' => ConfigItemKind.prioridad,
      _ => throw FormatException(
        'Tipo de elemento de configuración desconocido',
        view.kind,
      ),
    },
    view.key,
    view.present,
  );

  static AddProjectPreview addPreview(wire.AddProjectPreviewView view) => (
    project: project(view.project),
    configItems: List<ConfigItem>.unmodifiable(
      view.configItems.map(configItem),
    ),
  );
}
