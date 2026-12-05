import 'package:umbrella_desktop/modules/project_config/domain/entities/known_project.dart';
import 'package:umbrella_desktop/modules/project_config/domain/repositories/project_config_repository.dart';

class FakeProjectConfigRepository implements ProjectConfigRepository {
  @override
  Future<KnownProjects> listKnownProjects() async =>
      (projects: const <KnownProject>[], activeProjectId: null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
