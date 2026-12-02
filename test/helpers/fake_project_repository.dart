import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/repositories/project_repository.dart';

class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository(this.load);
  final Future<List<ProjectGroup>> Function() load;
  int listCalls = 0;

  @override
  Future<List<ProjectGroup>> listProjectGroups() {
    listCalls++;
    return load();
  }

  @override
  Future<Project> getProject(String id) async {
    for (final group in await load()) {
      for (final project in group.projects) {
        if (project.id == id) return project;
      }
    }
    throw ProjectFailureKind.notFound;
  }
}
