import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../usecases/add_project.dart';
import '../usecases/create_project.dart';

class ProjectController {
  ProjectController(ProjectRepository repository, {this.umbrellaProjectId})
    : _add = AddProject(repository),
      _create = CreateProject(repository);

  final String? umbrellaProjectId;

  final AddProject _add;
  final CreateProject _create;
  Future<Project> previewAddProject(
    String projectNodeId, {
    required void Function() onUnauthenticated,
  }) => _withSession(
    () => _add.preview(projectNodeId, umbrellaProjectId: umbrellaProjectId),
    onUnauthenticated,
  );

  Future<Project> addProject(
    String projectNodeId, {
    required void Function() onUnauthenticated,
  }) => _withSession(
    () => _add(projectNodeId, umbrellaProjectId: umbrellaProjectId),
    onUnauthenticated,
  );

  Future<Project> createProject(
    String title,
    String owner, {
    required void Function() onUnauthenticated,
  }) => _withSession(
    () => _create(title, owner, umbrellaProjectId: umbrellaProjectId),
    onUnauthenticated,
  );

  Future<T> _withSession<T>(
    Future<T> Function() operation,
    void Function() onUnauthenticated,
  ) async {
    try {
      return await operation();
    } on ProjectFailureKind catch (error) {
      if (error == ProjectFailureKind.unauthenticated) onUnauthenticated();
      rethrow;
    }
  }
}
