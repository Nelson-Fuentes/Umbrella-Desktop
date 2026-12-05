import '../../domain/entities/project_configuration.dart';
import '../../domain/repositories/project_config_repository.dart';

class LoadProjectConfiguration {
  const LoadProjectConfiguration(this.repository);
  final ProjectConfigRepository repository;

  Future<LoadedProjectConfiguration> call(String id) =>
      repository.loadProjectConfiguration(id);
}
