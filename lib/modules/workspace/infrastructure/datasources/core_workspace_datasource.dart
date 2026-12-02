import '../../../../src/rust/api/workspace.dart' as wire;
import '../../domain/enums/project_status.dart';

class CoreWorkspaceDatasource {
  const CoreWorkspaceDatasource();

  Future<List<wire.ProjectGroupView>> listProjectGroups() =>
      wire.listProjectGroups();

  Future<wire.ProjectView> getProject(String id) =>
      wire.getProject(projectId: id);

  Future<wire.ProjectPageView> listProjects(
    ProjectStatus group, {
    String? cursor,
    String? searchTerm,
  }) => wire.listProjects(
    group: switch (group) {
      ProjectStatus.pendienteDeAgregar => 'pendiente_de_agregar',
      ProjectStatus.agregado => 'agregado',
    },
    cursor: cursor,
    searchTerm: searchTerm,
  );

  Future<wire.AddProjectPreviewView> previewAddProject(String projectNodeId) =>
      wire.previewAddProject(projectNodeId: projectNodeId);

  Future<wire.ProjectView> addProject(String projectNodeId) =>
      wire.addProject(projectNodeId: projectNodeId);

  Future<wire.ProjectView> createProject(String title, String owner) =>
      wire.createProject(title: title, owner: owner);

  Future<wire.ProjectView> removeProject(String projectNodeId) =>
      wire.removeProject(projectNodeId: projectNodeId);
}
