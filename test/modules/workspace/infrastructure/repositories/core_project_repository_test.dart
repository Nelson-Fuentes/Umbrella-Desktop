import 'package:flutter_rust_bridge/flutter_rust_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/project_controller.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/workspace_controller.dart';
import 'package:umbrella_desktop/modules/workspace/domain/repositories/project_repository.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/datasources/core_workspace_datasource.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/repositories/core_project_repository.dart';
import 'package:umbrella_desktop/src/rust/api/workspace.dart' as wire;

class _WorkspaceDatasource extends CoreWorkspaceDatasource {
  String? errorCode;
  String status = 'new_status';

  @override
  Future<wire.ProjectView> getProject(String id) async {
    if (errorCode case final code?) throw AnyhowException(code);
    return wire.ProjectView(
      id: id,
      name: 'Proyecto',
      description: '',
      lastActivity: '2025-01-02T00:00:00Z',
      status: status,
      nodeId: id,
      title: 'Proyecto',
      owner: 'umbrella',
      number: 1,
      visibility: 'publico',
      htmlUrl: 'https://github.com/umbrella/projects/1',
      availability: 'disponible',
    );
  }

  @override
  Future<wire.ProjectView> removeProject(String projectNodeId) =>
      getProject(projectNodeId);

  @override
  Future<List<wire.ProjectGroupView>> listProjectGroups() async => [
    wire.ProjectGroupView(
      id: 'ungrouped',
      name: 'Sin grupo',
      projects: [await getProject('project')],
    ),
  ];
}

void main() {
  test('remove maps the returned project and handles an expired session', () async {
    final datasource = _WorkspaceDatasource()..status = 'pendiente_de_agregar';
    final repository = CoreProjectRepository(datasource);
    final controller = ProjectController(repository);
    var redirects = 0;

    final removed = await controller.removeProject(
      'PVT_test',
      onUnauthenticated: () => redirects++,
    );
    expect(removed.nodeId, 'PVT_test');
    expect(removed.status.name, 'pendienteDeAgregar');
    expect(removed.addedAt, isNull);
    expect(redirects, 0);

    datasource.errorCode = 'unauthenticated';
    await expectLater(
      controller.removeProject(
        'PVT_test',
        onUnauthenticated: () => redirects++,
      ),
      throwsA(ProjectFailureKind.unauthenticated),
    );
    expect(redirects, 1);
  });

  test('unknown status produces a retryable workspace error', () async {
    final datasource = _WorkspaceDatasource();
    final repository = CoreProjectRepository(datasource);
    final workspace = WorkspaceController(repository);
    addTearDown(workspace.dispose);
    await expectLater(repository.getProject('project'), throwsFormatException);
    await workspace.load();
    expect(workspace.state, isA<WorkspaceError>());
    datasource.status = 'agregado';
    await workspace.load();
    expect((workspace.state as WorkspaceData).groups.single.ungrouped, isTrue);
  });

  test('maps Core failures and signals unauthenticated in both controllers', () async {
    final datasource = _WorkspaceDatasource()..errorCode = 'unauthenticated';
    final repository = CoreProjectRepository(datasource);
    final workspace = WorkspaceController(repository);
    final project = ProjectController(repository);
    addTearDown(workspace.dispose);
    await workspace.load();
    expect((workspace.state as WorkspaceError).unauthenticated, isTrue);
    var redirects = 0;
    await expectLater(
      project.load('project', onUnauthenticated: () => redirects++),
      throwsA(ProjectFailureKind.unauthenticated),
    );
    expect(redirects, 1);
    datasource.errorCode = 'not_found';
    await expectLater(repository.getProject('project'), throwsA(ProjectFailureKind.notFound));
    datasource.errorCode = 'unexpected private diagnostic';
    await expectLater(repository.getProject('project'), throwsA(ProjectFailureKind.unavailable));
  });
}
