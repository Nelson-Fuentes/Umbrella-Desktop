import '../../domain/repositories/project_config_repository.dart';

class SwitchActiveProject {
  const SwitchActiveProject(this.repository);
  final ProjectConfigRepository repository;

  Future<ProjectChange> call(String id) => repository.switchActiveProject(id);
}
