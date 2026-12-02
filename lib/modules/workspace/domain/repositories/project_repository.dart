import '../entities/config_item.dart';
import '../entities/project.dart';
import '../entities/project_group.dart';
import '../enums/project_status.dart';

typedef ProjectPage = ({
  List<Project> items,
  String? nextCursor,
  bool hasMore,
});

typedef AddProjectPreview = ({
  Project project,
  List<ConfigItem> configItems,
});

abstract interface class ProjectRepository {
  Future<List<ProjectGroup>> listProjectGroups();
  Future<Project> getProject(String id);

  Future<ProjectPage> listProjects(
    ProjectStatus group, {
    String? cursor,
    String? searchTerm,
  });

  Future<AddProjectPreview> previewAddProject(String projectNodeId);
  Future<Project> addProject(String projectNodeId);
  Future<Project> createProject(String title, String owner);
  Future<Project> removeProject(String projectNodeId);
}

enum ProjectFailureKind implements Exception {
  unauthenticated,
  notFound,
  unavailable,
  sinPermisos,
  tituloDuplicado,
  errorConexion,
}
