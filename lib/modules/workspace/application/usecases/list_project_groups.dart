import '../../domain/entities/project_group.dart';
import '../../domain/repositories/project_repository.dart';

class ListProjectGroups {
  const ListProjectGroups(this._repository);

  final ProjectRepository _repository;

  Future<List<ProjectGroup>> call({String? umbrellaProjectId}) =>
      _repository.listProjectGroups(umbrellaProjectId: umbrellaProjectId);
}
