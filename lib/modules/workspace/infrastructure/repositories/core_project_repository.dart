import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;

import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/core_workspace_datasource.dart';
import '../mappers/project_mapper.dart';

class CoreProjectRepository implements ProjectRepository {
  const CoreProjectRepository(this._core);

  final CoreWorkspaceDatasource _core;

  @override
  Future<List<ProjectGroup>> listProjectGroups() => _query(
    () async => List.unmodifiable(
      (await _core.listProjectGroups()).map(ProjectMapper.group),
    ),
  );

  @override
  Future<Project> getProject(String id) =>
      _query(() async => ProjectMapper.project(await _core.getProject(id)));

  Future<T> _query<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on AnyhowException catch (error) {
      throw switch (error.message) {
        'unauthenticated' => ProjectFailureKind.unauthenticated,
        'not_found' => ProjectFailureKind.notFound,
        _ => ProjectFailureKind.unavailable,
      };
    }
  }
}
