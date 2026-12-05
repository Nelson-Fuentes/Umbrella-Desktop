import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import '../usecases/list_project_groups.dart';
import '../usecases/list_projects.dart';
import 'project_controller.dart';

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

/// Snapshot of the active listing for one group. Its cursor belongs to
/// [WorkspaceController.projectSearchTerm].
final class ProjectGroupListing {
  const ProjectGroupListing({
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.isLoading = false,
    this.error,
  });

  final List<Project> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoading;
  final WorkspaceError? error;
}

class WorkspaceController extends ChangeNotifier {
  WorkspaceController(this._repository)
    : _list = ListProjectGroups(_repository),
      _listProjects = ListProjects(_repository),
      _projectController = ProjectController(_repository);

  final ListProjectGroups _list;
  final ListProjects _listProjects;
  final ProjectRepository _repository;
  ProjectController _projectController;
  ProjectController get projectController => _projectController;

  String? get umbrellaProjectId => projectController.umbrellaProjectId;

  Future<void> setActiveUmbrellaProject(String? id) async {
    if (_disposed || umbrellaProjectId == id) return;
    final hadListings = _listings.isNotEmpty;
    final search = _projectSearchTerm;
    _projectController = ProjectController(_repository, umbrellaProjectId: id);
    _searchDebounce?.cancel();
    _listings.clear();
    _unfilteredListings.clear();

    final loading = load();
    if (hadListings) searchProjects(search);
    await loading;
  }

  WorkspaceState _state = const WorkspaceLoading();
  WorkspaceState get state => _state;

  final _listings = <ProjectStatus, ProjectGroupListing>{};
  final _unfilteredListings = <ProjectStatus, ProjectGroupListing>{};
  String _projectSearchTerm = '';
  String get projectSearchTerm => _projectSearchTerm;

  ProjectGroupListing projectListing(ProjectStatus group) =>
      _listings[group] ?? const ProjectGroupListing(isLoading: true);

  Timer? _searchDebounce;
  int _revision = 0;
  bool _disposed = false;

  Future<void> load() async {
    final revision = ++_revision;
    _setState(const WorkspaceLoading());
    WorkspaceState result;
    try {
      final groups = [
        for (final group in await _list(umbrellaProjectId: umbrellaProjectId))
          ProjectGroup(
            group.id,
            group.name,
            [
              for (final project in group.projects)
                if (project.status == ProjectStatus.pendienteDeAgregar) project,
            ],
            ungrouped: group.ungrouped,
          ),
      ].where((group) => group.projects.isNotEmpty).toList();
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

  void sessionUnavailable() {
    ++_revision;
    _setState(
      const WorkspaceError('Tu sesión ha expirado', unauthenticated: true),
    );
  }

  void projectAdded(Project project) {
    if (project.status == ProjectStatus.agregado) _projectChanged(project);
  }

  void _projectChanged(Project project) {
    if (_disposed) return;

    for (final group in const [ProjectStatus.pendienteDeAgregar]) {
      if (_unfilteredListings[group] case final cached?) {
        _unfilteredListings[group] = _listingAfterChange(
          cached,
          group,
          project,
          '',
        );
      }
    }

    final term = _projectSearchTerm;
    final requests = <ProjectStatus, ProjectGroupListing>{};
    for (final group in const [ProjectStatus.pendienteDeAgregar]) {
      final listing = _listingAfterChange(
        projectListing(group),
        group,
        project,
        term,
      );
      _listings[group] = listing;
      if (listing.isLoading) requests[group] = listing;
    }

    unawaited(load());
    for (final request in requests.entries) {
      if (!_disposed && identical(_listings[request.key], request.value)) {
        unawaited(_fetchProjectPage(request.key, request.value, term));
      }
    }
  }

  ProjectGroupListing _listingAfterChange(
    ProjectGroupListing listing,
    ProjectStatus group,
    Project project,
    String term,
  ) => ProjectGroupListing(
    items: List<Project>.unmodifiable([
      if (group == project.status && project.title.toLowerCase().contains(term))
        project,
      for (final item in listing.items)
        if (item.nodeId != project.nodeId) item,
    ]),
    nextCursor: listing.nextCursor,
    hasMore: listing.hasMore,
    isLoading: listing.isLoading,
    error: listing.error,
  );

  void searchProjects(String value) {
    final term = value.trim().toLowerCase();
    if (_disposed || (_listings.isNotEmpty && term == _projectSearchTerm)) {
      return;
    }

    _searchDebounce?.cancel();
    _projectSearchTerm = term;
    final requests = <ProjectStatus, ProjectGroupListing>{};

    for (final group in const [ProjectStatus.pendienteDeAgregar]) {
      final cached = _unfilteredListings[group];
      if (term.isEmpty && cached != null) {
        _listings[group] = cached;
        continue;
      }

      final listing = ProjectGroupListing(
        items: List.unmodifiable([
          for (final project in cached?.items ?? const <Project>[])
            if (project.title.toLowerCase().contains(term)) project,
        ]),
        isLoading: cached == null || cached.hasMore,
      );
      _listings[group] = listing;
      if (listing.isLoading) requests[group] = listing;
    }

    if (requests.isNotEmpty) {
      void fetchRequestedPages() {
        for (final request in requests.entries) {
          if (!_disposed && identical(_listings[request.key], request.value)) {
            unawaited(_fetchProjectPage(request.key, request.value, term));
          }
        }
      }

      if (term.isEmpty) {
        notifyListeners();
        fetchRequestedPages();
        return;
      }
      _searchDebounce = Timer(
        const Duration(milliseconds: 250),
        fetchRequestedPages,
      );
    }

    notifyListeners();
  }

  void refreshProjects() {
    if (_disposed) return;
    _listings.clear();
    _unfilteredListings.clear();
    searchProjects(_projectSearchTerm);
    unawaited(load());
  }

  Future<void> loadMoreProjects(ProjectStatus group) async {
    final listing = _listings[group];
    if (_disposed ||
        listing == null ||
        listing.isLoading ||
        (!listing.hasMore && listing.error == null)) {
      return;
    }

    final term = _projectSearchTerm;
    final request = ProjectGroupListing(
      items: listing.items,
      nextCursor: listing.nextCursor,
      hasMore: listing.hasMore,
      isLoading: true,
    );
    _listings[group] = request;
    notifyListeners();
    if (_disposed || !identical(_listings[group], request)) return;
    await _fetchProjectPage(group, request, term);
  }

  Future<void> _fetchProjectPage(
    ProjectStatus group,
    ProjectGroupListing request,
    String term,
  ) async {
    ProjectGroupListing result;
    try {
      final page = await _listProjects(
        group,
        umbrellaProjectId: umbrellaProjectId,
        cursor: request.nextCursor,
        searchTerm: term.isEmpty ? null : term,
      );
      if (page.hasMore &&
          (page.nextCursor == null || page.nextCursor == request.nextCursor)) {
        throw StateError(
          'La página no incluye un cursor de continuación válido',
        );
      }

      final byId = <String, Project>{
        for (final project in request.items) project.nodeId: project,
        for (final project in page.items) project.nodeId: project,
      };
      result = ProjectGroupListing(
        items: List.unmodifiable(byId.values),
        nextCursor: page.hasMore ? page.nextCursor : null,
        hasMore: page.hasMore,
      );
    } on ProjectFailureKind catch (error) {
      result = _failedProjectPage(request, error);
    } catch (_) {
      result = _failedProjectPage(request);
    }

    if (_disposed || !identical(_listings[group], request)) return;
    if (term.isEmpty && result.error == null) {
      _unfilteredListings[group] = result;
    }
    _listings[group] = result;
    notifyListeners();
  }

  ProjectGroupListing _failedProjectPage(
    ProjectGroupListing request, [
    ProjectFailureKind? failure,
  ]) => ProjectGroupListing(
    items: request.items,
    nextCursor: request.nextCursor,
    hasMore: request.hasMore,
    error: WorkspaceError(
      failure == ProjectFailureKind.errorConexion
          ? 'Se perdió la conexión con GitHub. Reintenta para cargar tus proyectos.'
          : 'No pudimos cargar tus proyectos',
      unauthenticated: failure == ProjectFailureKind.unauthenticated,
    ),
  );

  void _setState(WorkspaceState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounce?.cancel();
    super.dispose();
  }
}
