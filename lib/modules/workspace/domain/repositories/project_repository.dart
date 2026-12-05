import '../entities/project.dart';
import '../entities/project_group.dart';
import '../enums/project_status.dart';

typedef ProjectPage = ({List<Project> items, String? nextCursor, bool hasMore});

abstract interface class ProjectRepository {
  Future<List<ProjectGroup>> listProjectGroups({String? umbrellaProjectId});

  Future<ProjectPage> listProjects(
    ProjectStatus group, {
    String? umbrellaProjectId,
    String? cursor,
    String? searchTerm,
  });

  Future<Project> previewAddProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  });
  Future<Project> addProject(String projectNodeId, {String? umbrellaProjectId});
  Future<Project> createProject(
    String title,
    String owner, {
    String? umbrellaProjectId,
  });
}

enum ProjectFailureKind implements Exception {
  unauthenticated,
  notFound,
  unavailable,
  sinPermisos,
  tituloDuplicado,
  errorConexion,
}
