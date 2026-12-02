import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/workspace_controller.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/availability.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';

import '../../../../helpers/fake_project_repository.dart';

void main() {
  test('loads data, empty groups and errors', () async {
    var response = Completer<List<ProjectGroup>>();
    final controller = WorkspaceController(
      FakeProjectRepository(() => response.future),
    );
    addTearDown(controller.dispose);

    final pending = controller.load();
    expect(controller.state, isA<WorkspaceLoading>());
    final project = Project(
      'one',
      'Uno',
      '',
      DateTime.utc(2026),
      ProjectStatus.pendienteDeAgregar,
      owner: 'umbrella',
      number: 1,
      visibility: ProjectVisibility.publico,
      htmlUrl: 'https://github.com/umbrella/projects/1',
      availability: Availability.disponible,
    );
    response.complete([
      ProjectGroup('group', 'Grupo', [project]),
    ]);
    await pending;
    expect(
      (controller.state as WorkspaceData).groups.single.projects.single,
      project,
    );

    response = Completer();
    final empty = controller.load();
    response.complete([const ProjectGroup('empty', 'Vacío', [])]);
    await empty;
    expect(controller.state, isA<WorkspaceEmpty>());

    response = Completer();
    final failed = controller.load();
    response.completeError(Exception('error'));
    await failed;
    expect(controller.state, isA<WorkspaceError>());
  });
}
