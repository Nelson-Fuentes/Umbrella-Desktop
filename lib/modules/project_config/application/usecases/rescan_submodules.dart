import '../../domain/entities/project_configuration.dart';
import '../../domain/repositories/project_config_repository.dart';

class RescanSubmodules {
  const RescanSubmodules(this.repository);
  final ProjectConfigRepository repository;

  Future<List<RecognizedSubmodule>> call(String id) =>
      repository.rescanSubmodules(id);
}
