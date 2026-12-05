import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

class CreateProject {
  const CreateProject(this._repository);

  final ProjectRepository _repository;

  Future<Project> call(
    String title,
    String owner, {
    String? umbrellaProjectId,
  }) => _repository.createProject(
    title,
    owner,
    umbrellaProjectId: umbrellaProjectId,
  );
}
