import 'package:flutter/foundation.dart';

import '../../domain/entities/project_group.dart';
import '../../domain/repositories/project_repository.dart';
import '../usecases/list_project_groups.dart';

sealed class WorkspaceState {
  const WorkspaceState();
}

final class WorkspaceLoading extends WorkspaceState {
  const WorkspaceLoading();
}

final class WorkspaceData extends WorkspaceState {
  const WorkspaceData(this.groups);
  final List<ProjectGroup> groups;
}

final class WorkspaceEmpty extends WorkspaceState {
  const WorkspaceEmpty();
}

final class WorkspaceError extends WorkspaceState {
  const WorkspaceError(this.message, {this.unauthenticated = false});
  final String message;
  final bool unauthenticated;
}

class WorkspaceController extends ChangeNotifier {
  WorkspaceController(ProjectRepository repository)
    : _list = ListProjectGroups(repository);

  final ListProjectGroups _list;
  WorkspaceState _state = const WorkspaceLoading();
  WorkspaceState get state => _state;

  int _revision = 0;
  bool _disposed = false;

  Future<void> load() async {
    final revision = ++_revision;
    _setState(const WorkspaceLoading());
    WorkspaceState result;
    try {
      final groups = (await _list())
          .where((group) => group.projects.isNotEmpty)
          .toList();
      result = groups.isEmpty ? const WorkspaceEmpty() : WorkspaceData(groups);
    } on ProjectFailureKind catch (error) {
      result = WorkspaceError(
        'No pudimos cargar tus proyectos',
        unauthenticated: error == ProjectFailureKind.unauthenticated,
      );
    } catch (_) {
      result = const WorkspaceError('No pudimos cargar tus proyectos');
    }
    if (revision == _revision) _setState(result);
  }

  void _setState(WorkspaceState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
