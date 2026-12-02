import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

class AddProject {
  const AddProject(this._repository);

  final ProjectRepository _repository;

  Future<AddProjectPreview> preview(String projectNodeId) =>
      _repository.previewAddProject(projectNodeId);

  Future<Project> call(String projectNodeId) =>
      _repository.addProject(projectNodeId);
}
