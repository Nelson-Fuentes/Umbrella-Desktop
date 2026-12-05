import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';

class ListProjects {
  const ListProjects(this._repository);

  final ProjectRepository _repository;

  Future<ProjectPage> call(
    ProjectStatus group, {
    String? umbrellaProjectId,
    String? cursor,
    String? searchTerm,
  }) => _repository.listProjects(
    group,
    umbrellaProjectId: umbrellaProjectId,
    cursor: cursor,
    searchTerm: searchTerm,
  );
}
