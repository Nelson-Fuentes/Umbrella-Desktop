import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

class AddProject {
  const AddProject(this._repository);

  final ProjectRepository _repository;

  Future<Project> preview(String projectNodeId, {String? umbrellaProjectId}) =>
      _repository.previewAddProject(
        projectNodeId,
        umbrellaProjectId: umbrellaProjectId,
      );

  Future<Project> call(String projectNodeId, {String? umbrellaProjectId}) =>
      _repository.addProject(
        projectNodeId,
        umbrellaProjectId: umbrellaProjectId,
      );
}
