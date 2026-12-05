import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/domain/repositories/project_repository.dart';

class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository(
    this.load, {
    this.onPreviewAddProject,
    this.onAddProject,
    this.onCreateProject,
  });

  final Future<List<ProjectGroup>> Function() load;
  final Future<Project> Function(String)? onPreviewAddProject;
  final Future<Project> Function(String)? onAddProject;
  final Future<Project> Function(String title, String owner)? onCreateProject;
  int listCalls = 0;

  @override
  Future<List<ProjectGroup>> listProjectGroups({String? umbrellaProjectId}) {
    listCalls++;
    return load();
  }

  @override
  Future<ProjectPage> listProjects(
    ProjectStatus group, {
    String? umbrellaProjectId,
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
  Future<Project> previewAddProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  }) async =>
      onPreviewAddProject?.call(projectNodeId) ??
      (throw UnimplementedError('Configure onPreviewAddProject for this test'));

  @override
  Future<Project> addProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  }) async =>
      onAddProject?.call(projectNodeId) ??
      (throw UnimplementedError('Configure onAddProject for this test'));

  @override
  Future<Project> createProject(
    String title,
    String owner, {
    String? umbrellaProjectId,
  }) async =>
      onCreateProject?.call(title, owner) ??
      (throw UnimplementedError('Configure onCreateProject for this test'));
}
