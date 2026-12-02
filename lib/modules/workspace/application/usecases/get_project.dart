import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

class GetProject {
  const GetProject(this._repository);

  final ProjectRepository _repository;

  Future<Project> call(String id) => _repository.getProject(id);
}
