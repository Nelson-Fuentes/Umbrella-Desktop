import '../../../../src/rust/api/workspace.dart' as wire;
import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/enums/project_status.dart';

abstract final class ProjectMapper {
  static Project project(wire.ProjectView view) => Project(
    view.id,
    view.name,
    view.description,
    DateTime.parse(view.lastActivity),
    switch (view.status) {
      'active' => ProjectStatus.active,
      'paused' => ProjectStatus.paused,
      'archived' => ProjectStatus.archived,
      _ => throw FormatException('Estado de proyecto desconocido', view.status),
    },
  );

  static ProjectGroup group(wire.ProjectGroupView view) => ProjectGroup(
    view.id,
    view.name,
    List.unmodifiable(view.projects.map(project)),
    ungrouped: view.id == 'ungrouped',
  );
}
