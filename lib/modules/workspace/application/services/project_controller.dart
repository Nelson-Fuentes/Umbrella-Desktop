import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../usecases/get_project.dart';

class ProjectController {
  ProjectController(ProjectRepository repository)
    : _get = GetProject(repository);

  final GetProject _get;

  Future<Project> load(
    String id, {
    required void Function() onUnauthenticated,
  }) async {
    try {
      return await _get(id);
    } on ProjectFailureKind catch (error) {
      if (error == ProjectFailureKind.unauthenticated) onUnauthenticated();
      rethrow;
    }
  }
}
