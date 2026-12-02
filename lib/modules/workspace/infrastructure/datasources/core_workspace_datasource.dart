import '../../../../src/rust/api/workspace.dart' as wire;

class CoreWorkspaceDatasource {
  const CoreWorkspaceDatasource();

  Future<List<wire.ProjectGroupView>> listProjectGroups() =>
      wire.listProjectGroups();

  Future<wire.ProjectView> getProject(String id) =>
      wire.getProject(projectId: id);
}
