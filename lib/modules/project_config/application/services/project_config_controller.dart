import '../../../../shared/errors/user_message.dart';

import 'package:flutter/foundation.dart';

import '../../domain/entities/known_project.dart';
import '../../domain/entities/project_configuration.dart';
import '../../domain/enums/schema_compatibility_status.dart';
import '../../domain/repositories/project_config_repository.dart';
import '../usecases/load_project_configuration.dart';
import '../usecases/rescan_submodules.dart';
import '../usecases/save_workflow.dart';
import '../usecases/switch_active_project.dart';

class ProjectConfigController extends ChangeNotifier {
  ProjectConfigController(this._repository);

  final ProjectConfigRepository _repository;
  List<KnownProject> projects = const [];
  String? activeProjectId;
  ProjectConfiguration? configuration;
  ProjectConfiguration? _savedConfiguration;
  SchemaCompatibilityStatus compatibility =
      SchemaCompatibilityStatus.unconfigured;
  int? currentSchemaVersion;
  bool busy = false;
  bool _loaded = false;
  bool _disposed = false;
  String? error;
  String? localSyncWarning;
  String? projectsError;
  String? selectionError;
  bool loadingProjects = true;

  KnownProject? get activeProject =>
      projects.where((project) => project.id == activeProjectId).firstOrNull;
  bool get readOnly => compatibility == SchemaCompatibilityStatus.toolOutdated;
  bool get canWrite => _loaded && !readOnly && !busy && !_disposed;
  bool get hasUnsavedChanges {
    final draft = configuration;
    final saved = _savedConfiguration;
    if (draft == null || saved == null) return false;
    return _vaultDetails(draft.vaultRepository) !=
            _vaultDetails(saved.vaultRepository) ||
        !listEquals(draft.submodules, saved.submodules) ||
        !listEquals(draft.workflow, saved.workflow);
  }

  bool get canSave {
    final draft = configuration;
    return canWrite &&
        hasUnsavedChanges &&
        draft != null &&
        SaveWorkflow.validationError(draft.workflow) == null;
  }

  static Object? _vaultDetails(RepositoryRef? vault) => vault == null
      ? null
      : (
          vault.fullName.toLowerCase(),
          vault.provider,
          vault.isPrivate,
          vault.origin,
        );

  Future<void> load() => _run(() async {
    final hadDraft = hasUnsavedChanges;
    _loaded = false;
    loadingProjects = true;
    projectsError = null;
    selectionError = null;
    notifyListeners();
    late final KnownProjects known;
    try {
      known = await _repository.listKnownProjects();
    } catch (_) {
      projectsError = 'No pudimos cargar tus proyectos Umbrella.';
      rethrow;
    } finally {
      loadingProjects = false;
    }
    if (activeProjectId != known.activeProjectId) {
      configuration = null;
      _savedConfiguration = null;
      compatibility = SchemaCompatibilityStatus.unconfigured;
    }
    projects = known.projects;
    activeProjectId = known.activeProjectId;
    if (!_disposed) notifyListeners();
    final id = activeProjectId;
    if (id != null) {
      final loaded = await LoadProjectConfiguration(_repository)(id);
      final draft = configuration;
      final fresh = loaded.configuration;
      configuration = hadDraft && draft != null && fresh != null
          ? fresh.edit(
              vaultRepository: draft.vaultRepository,
              submodules: draft.submodules,
              workflow: draft.workflow,
            )
          : fresh;
      _savedConfiguration = loaded.configuration ?? _savedConfiguration;
      compatibility = loaded.compatibility;
      currentSchemaVersion = loaded.currentSchemaVersion;
    }
    _loaded = true;
  });

  Future<void> switchProject(String id) async {
    if (id == activeProjectId) return;
    await _run(() async {
      selectionError = null;
      try {
        _accept(await SwitchActiveProject(_repository)(id));
      } catch (_) {
        selectionError = 'No pudimos cambiar el proyecto activo.';
        rethrow;
      }
    });
  }

  Future<bool> removeProject(String id) => _run(() async {
    await _repository.removeKnownProject(id);
    projects = projects.where((project) => project.id != id).toList();
    if (activeProjectId == id) {
      activeProjectId = null;
      configuration = null;
      _savedConfiguration = null;
      compatibility = SchemaCompatibilityStatus.unconfigured;
      currentSchemaVersion = null;
    }
    selectionError = null;
  });

  Future<List<AdminRepository>> adminRepositories() async {
    final entries = await _repository.listAdminRepositories();
    final vault = configuration?.vaultRepository;
    return [
      for (final entry in entries)
        (
          repository: entry.repository,
          linkedAs: entry.linkedAs == RepositoryRole.specs
              ? RepositoryRole.specs
              : entry.repository.matches(vault)
              ? RepositoryRole.vault
              : null,
        ),
    ];
  }

  Future<LocalRepository> inspectLocalRepository(String path) =>
      _repository.inspectLocalRepository(path);

  Future<List<String>> destinationOwners() =>
      _repository.listDestinationOwners();

  Future<SchemaCompatibilityStatus?> projectCompatibility(String id) async {
    try {
      return (await _repository.loadProjectConfiguration(id)).compatibility;
    } catch (_) {
      return null;
    }
  }

  Future<ProjectConfiguration?> previewSetup(RepositoryAddress specs) =>
      _prepare(() => _repository.previewSetup(specs));

  Future<RepositoryRef?> createForSetup(
    RepositoryRole role,
    RepositoryDraft draft,
  ) => _prepare(() => _repository.createSetupRepository(role, draft));

  Future<RepositoryRef?> publishForSetup(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  ) => _prepare(() => _repository.publishSetupRepository(role, path, draft));

  Future<String?> lastCloneParent() => _repository.lastCloneParent();

  Future<List<RecognizedSubmodule>?> previewLocalSubmodules(String path) =>
      _prepare(() => _repository.previewLocalSubmodules(path));

  Future<String?> inspectCloneDestination(
    RepositoryAddress specs,
    String parent,
    String folder,
  ) => _repository.inspectCloneDestination(specs, parent, folder);

  RepositoryClone cloneSpecs(
    RepositoryAddress specs,
    String parent,
    String folder, {
    required bool submodules,
    bool reuseExisting = false,
  }) => _repository.cloneSpecs(
    specs,
    parent,
    folder,
    submodules: submodules,
    reuseExisting: reuseExisting,
  );

  Future<bool> confirmSetup(
    ProjectConfiguration draft,
    String? path, {
    String? githubProjectNodeId,
  }) => _write(
    () => _repository.confirmSetup(
      draft,
      path,
      githubProjectNodeId: githubProjectNodeId,
    ),
  );

  Future<T?> _prepare<T>(Future<T> Function() operation) async {
    if (!canWrite) return null;
    T? result;
    await _run(() async => result = await operation());
    return result;
  }

  Future<bool> link(RepositoryRole role, RepositoryAddress address) =>
      _write(() => _repository.linkRepository(role, address), role: role);
  Future<bool> create(RepositoryRole role, RepositoryDraft draft) =>
      _write(() => _repository.createRepository(role, draft), role: role);
  Future<bool> linkLocal(RepositoryRole role, String path) =>
      _write(() => _repository.linkLocalRepository(role, path), role: role);
  Future<bool> publish(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  ) => _write(
    () => _repository.publishLocalRepository(role, path, draft),
    role: role,
  );
  Future<bool> replace(RepositoryRole role, RepositoryAddress? address) =>
      _write(() => _repository.replaceRepository(role, address), role: role);

  Future<bool> useSubmoduleAsVault(RepositoryAddress address) {
    final id = activeProjectId;
    if (id == null || configuration == null) return Future.value(false);
    return _write(
      () => _repository.linkSubmoduleAsVault(id, address),
      role: RepositoryRole.vault,
    );
  }

  Future<void> rescan() async {
    final config = configuration;
    final id = activeProjectId;
    if (!canWrite || config == null || id == null) return;
    await _run(() async {
      final modules = await RescanSubmodules(_repository)(id);
      configuration = config.edit(
        vaultRepository: config.vaultRepository,
        submodules: modules,
      );
    });
  }

  Future<List<WorkflowStatus>?> restoreWorkflow() async {
    if (!canWrite) return null;
    List<WorkflowStatus>? statuses;
    await _run(() async => statuses = await _repository.defaultWorkflow());
    return statuses;
  }

  void editWorkflow(List<WorkflowStatus> statuses) {
    final config = configuration;
    if (!canWrite || config == null || listEquals(config.workflow, statuses)) {
      return;
    }
    configuration = config.edit(
      vaultRepository: config.vaultRepository,
      workflow: statuses,
    );
    notifyListeners();
  }

  void discardChanges() {
    if (!canWrite || !hasUnsavedChanges) return;
    configuration = _savedConfiguration;
    error = null;
    notifyListeners();
  }

  Future<bool> saveConfiguration() async {
    final id = activeProjectId;
    final draft = configuration;
    if (!canSave || id == null || draft == null) return false;
    return _write(() => _repository.saveConfiguration(id, draft));
  }

  Future<bool> _write(
    Future<ProjectChange> Function() operation, {
    RepositoryRole? role,
  }) async {
    if (!canWrite) return false;
    return _run(() async {
      final change = await operation();
      if (role == RepositoryRole.vault) {
        configuration = configuration?.edit(
          vaultRepository: change.configuration?.vaultRepository,
        );
      } else {
        _accept(change);
      }
    });
  }

  void _accept(ProjectChange change) {
    localSyncWarning = change.localSyncWarning;
    _loaded = true;
    projectsError = null;
    selectionError = null;
    activeProjectId = change.project.id;
    projects = [
      change.project,
      for (final project in projects)
        if (project.id != activeProjectId)
          KnownProject(
            id: project.id,
            owner: project.owner,
            name: project.name,
            provider: project.provider,
            localPath: project.localPath,
            lastOpenedAt: project.lastOpenedAt,
          ),
    ];
    configuration = change.configuration;
    _savedConfiguration = configuration;
    compatibility = change.compatibility;
  }

  Future<bool> _run(Future<void> Function() operation) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } catch (failure) {
      error = userMessage(failure);
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
