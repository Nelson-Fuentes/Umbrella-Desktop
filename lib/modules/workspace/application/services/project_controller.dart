import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../usecases/add_project.dart';
import '../usecases/create_project.dart';
import '../usecases/get_project.dart';
import '../usecases/remove_project.dart';

class ProjectController {
  ProjectController(ProjectRepository repository)
    : _get = GetProject(repository),
      _add = AddProject(repository),
      _create = CreateProject(repository),
      _remove = RemoveProject(repository);

  final GetProject _get;
  final AddProject _add;
  final CreateProject _create;
  final RemoveProject _remove;

  Future<Project> removeProject(
    String projectNodeId, {
    required void Function() onUnauthenticated,
  }) => _withSession(() => _remove(projectNodeId), onUnauthenticated);

  Future<Project> load(
    String id, {
    required void Function() onUnauthenticated,
  }) => _withSession(() => _get(id), onUnauthenticated);

  Future<AddProjectPreview> previewAddProject(
    String projectNodeId, {
    required void Function() onUnauthenticated,
  }) => _withSession(() => _add.preview(projectNodeId), onUnauthenticated);

  Future<Project> addProject(
    String projectNodeId, {
    required void Function() onUnauthenticated,
  }) => _withSession(() => _add(projectNodeId), onUnauthenticated);

  Future<Project> createProject(
    String title,
    String owner, {
    required void Function() onUnauthenticated,
  }) => _withSession(() => _create(title, owner), onUnauthenticated);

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
