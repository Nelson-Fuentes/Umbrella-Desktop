import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;

import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/core_workspace_datasource.dart';
import '../mappers/project_mapper.dart';
import '../project_error_diagnostic.dart';

class CoreProjectRepository implements ProjectRepository {
  const CoreProjectRepository(this._core);

  final CoreWorkspaceDatasource _core;

  @override
  Future<List<ProjectGroup>> listProjectGroups({String? umbrellaProjectId}) =>
      _query(
        () async => List.unmodifiable(
          (await _core.listProjectGroups(
            umbrellaProjectId: umbrellaProjectId,
          )).map(ProjectMapper.group),
        ),
      );

  @override
  Future<ProjectPage> listProjects(
    ProjectStatus group, {
    String? umbrellaProjectId,
    String? cursor,
    String? searchTerm,
  }) => _query(
    () async => ProjectMapper.page(
      await _core.listProjects(
        group,
        umbrellaProjectId: umbrellaProjectId,
        cursor: cursor,
        searchTerm: searchTerm,
      ),
    ),
  );

  @override
  Future<Project> previewAddProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  }) => _query(
    () async => ProjectMapper.project(
      await _core.previewAddProject(
        projectNodeId,
        umbrellaProjectId: umbrellaProjectId,
      ),
    ),
    includeDiagnostic: true,
  );

  @override
  Future<Project> addProject(
    String projectNodeId, {
    String? umbrellaProjectId,
  }) => _query(
    () async => ProjectMapper.project(
      await _core.addProject(
        projectNodeId,
        umbrellaProjectId: umbrellaProjectId,
      ),
    ),
    includeDiagnostic: true,
  );

  @override
  Future<Project> createProject(
    String title,
    String owner, {
    String? umbrellaProjectId,
  }) => _query(
    () async => ProjectMapper.project(
      await _core.createProject(
        title,
        owner,
        umbrellaProjectId: umbrellaProjectId,
      ),
    ),
    includeDiagnostic: true,
  );

  Future<T> _query<T>(
    Future<T> Function() request, {
    bool includeDiagnostic = false,
  }) async {
    try {
      return await request();
    } on AnyhowException catch (error, stackTrace) {
      logProjectError(error, stackTrace);
      final kind = switch (error.message) {
        'unauthenticated' => ProjectFailureKind.unauthenticated,
        'not_found' => ProjectFailureKind.notFound,
        'sin_permisos' => ProjectFailureKind.sinPermisos,
        'titulo_duplicado' => ProjectFailureKind.tituloDuplicado,
        'error_conexion' => ProjectFailureKind.errorConexion,
        _ => ProjectFailureKind.unavailable,
      };
      if (includeDiagnostic && kind == ProjectFailureKind.unavailable) {
        final detail = error.message == 'internal'
            ? 'internal'
            : 'AnyhowException';
        Error.throwWithStackTrace(ProjectErrorDiagnostic(detail), stackTrace);
      }
      Error.throwWithStackTrace(kind, stackTrace);
    } catch (error, stackTrace) {
      if (!includeDiagnostic) rethrow;

      final detail = projectErrorDetail(error, stackTrace);
      Error.throwWithStackTrace(ProjectErrorDiagnostic(detail), stackTrace);
    }
  }
}
