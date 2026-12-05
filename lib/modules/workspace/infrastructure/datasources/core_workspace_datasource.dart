import '../../../../src/rust/api/workspace.dart' as wire;
import '../../domain/enums/project_status.dart';

class CoreWorkspaceDatasource {
  const CoreWorkspaceDatasource();

  Future<List<wire.ProjectGroupView>> listProjectGroups({
    String? umbrellaProjectId,
  }) => wire.listProjectGroups(umbrellaProjectId: umbrellaProjectId);

  Future<wire.ProjectPageView> listProjects(
    ProjectStatus group, {
    String? umbrellaProjectId,
    String? cursor,
    String? searchTerm,
  }) => wire.listProjects(
    group: switch (group) {
      ProjectStatus.pendienteDeAgregar => 'pendiente_de_agregar',
      ProjectStatus.agregado => 'agregado',
    },
    umbrellaProjectId: umbrellaProjectId,
    cursor: cursor,
    searchTerm: searchTerm,
  );

  Future<wire.ProjectView> previewAddProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  }) => wire.previewAddProject(
    projectNodeId: projectNodeId,
    umbrellaProjectId: umbrellaProjectId,
  );

  Future<wire.ProjectView> addProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  }) => wire.addProject(
    projectNodeId: projectNodeId,
    umbrellaProjectId: umbrellaProjectId,
  );

  Future<wire.ProjectView> createProject(
    String title,
    String owner, {
    String? umbrellaProjectId,
  }) => wire.createProject(
    title: title,
    owner: owner,
    umbrellaProjectId: umbrellaProjectId,
  );
}
