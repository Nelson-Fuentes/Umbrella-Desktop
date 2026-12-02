import '../entities/project.dart';
import '../entities/project_group.dart';

abstract interface class ProjectRepository {
  Future<List<ProjectGroup>> listProjectGroups();
  Future<Project> getProject(String id);
}

enum ProjectFailureKind implements Exception {
  unauthenticated,
  notFound,
  unavailable,
}
