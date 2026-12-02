import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

class RemoveProject {
  const RemoveProject(this._repository);

  final ProjectRepository _repository;

  Future<Project> call(String projectNodeId) =>
      _repository.removeProject(projectNodeId);
}
