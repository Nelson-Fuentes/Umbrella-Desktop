import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/domain/repositories/project_repository.dart';

class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository(
    this.load, {
    this.onPreviewAddProject,
    this.onAddProject,
    this.onRemoveProject,
  });

  final Future<List<ProjectGroup>> Function() load;
  final Future<AddProjectPreview> Function(String)? onPreviewAddProject;
  final Future<Project> Function(String)? onAddProject;
  final Future<Project> Function(String)? onRemoveProject;
  int listCalls = 0;

  @override
  Future<List<ProjectGroup>> listProjectGroups() {
    listCalls++;
    return load();
  }

  @override
  Future<Project> getProject(String id) async {
    for (final group in await load()) {
      for (final project in group.projects) {
        if (project.id == id) return project;
      }
    }
    throw ProjectFailureKind.notFound;
  }

  @override
  Future<ProjectPage> listProjects(
    ProjectStatus group, {
    String? cursor,
    String? searchTerm,
  }) async {
    final term = searchTerm?.trim().toLowerCase() ?? '';
    final items = <Project>[
      for (final projectGroup in await load())
        for (final project in projectGroup.projects)
          if (project.status == group &&
              project.title.toLowerCase().contains(term))
            project,
    ];
    return (items: items, nextCursor: null, hasMore: false);
  }

  @override
  Future<AddProjectPreview> previewAddProject(String projectNodeId) async =>
      onPreviewAddProject?.call(projectNodeId) ??
      (throw UnimplementedError('Configure onPreviewAddProject for this test'));

  @override
  Future<Project> addProject(String projectNodeId) async =>
      onAddProject?.call(projectNodeId) ??
      (throw UnimplementedError('Configure onAddProject for this test'));

  @override
  Future<Project> createProject(String title, String owner) =>
      throw UnimplementedError('createProject is not exercised by this fake yet');

  @override
  Future<Project> removeProject(String projectNodeId) async =>
      onRemoveProject?.call(projectNodeId) ??
      (throw UnimplementedError('Configure onRemoveProject for this test'));
}
