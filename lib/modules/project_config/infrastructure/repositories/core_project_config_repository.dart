import '../../../../shared/errors/user_message.dart';

import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;

import '../../../../src/rust/api/project_config.dart' as ffi;
import '../../domain/entities/known_project.dart';
import '../../domain/entities/project_configuration.dart';
import '../../domain/enums/schema_compatibility_status.dart';
import '../../domain/repositories/project_config_repository.dart';

class CoreProjectConfigRepository implements ProjectConfigRepository {
  const CoreProjectConfigRepository();

  @override
  Future<String?> lastCloneParent() => _call(ffi.lastCloneParent);

  @override
  Future<List<RecognizedSubmodule>> previewLocalSubmodules(String path) async =>
      (await _call(
        () => ffi.previewLocalSubmodules(path: path),
      )).map(_submodule).toList();

  @override
  Future<String?> inspectCloneDestination(
    RepositoryAddress specs,
    String parent,
    String folder,
  ) => _call(
    () => ffi.inspectCloneDestination(
      specs: _address(specs),
      parent: parent,
      folder: folder,
    ),
  );

  @override
  RepositoryClone cloneSpecs(
    RepositoryAddress specs,
    String parent,
    String folder, {
    required bool submodules,
    bool reuseExisting = false,
  }) {
    final job = ffi.createCloneJob();
    return (
      result: _call(
        () => job.run(
          specs: _address(specs),
          parent: parent,
          folder: folder,
          submodules: submodules,
          reuseExisting: reuseExisting,
        ),
      ),
      cancel: job.cancel,
      progress: job.progress,
      submoduleFailure: job.submoduleFailure,
      skipSubmodule: job.skipSubmodule,
    );
  }

  @override
  Future<List<String>> listDestinationOwners() =>
      _call(ffi.listDestinationOwners);

  @override
  Future<RepositoryRef> createSetupRepository(
    RepositoryRole role,
    RepositoryDraft draft,
  ) async => _repository(
    await _call(() => ffi.createSetupRepository(input: _draft(role, draft))),
  );

  @override
  Future<RepositoryRef> publishSetupRepository(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  ) async => _repository(
    await _call(
      () => ffi.publishSetupRepository(
        input: _draft(role, draft),
        localPath: path,
      ),
    ),
  );

  @override
  Future<ProjectConfiguration> previewSetup(RepositoryAddress specs) async =>
      _configuration(
        await _call(() => ffi.previewSetup(specs: _address(specs))),
      )!;

  @override
  Future<ProjectChange> confirmSetup(
    ProjectConfiguration draft,
    String? localPath, {
    String? githubProjectNodeId,
  }) => _change(
    () => ffi.confirmSetupWithGithubProject(
      specs: _reference(draft.specsRepository),
      localPath: localPath,
      githubProjectNodeId: githubProjectNodeId,
      vault: draft.vaultRepository == null
          ? null
          : _reference(draft.vaultRepository!),
      workflow: [
        for (final status in draft.workflow)
          ffi.WorkflowStatusInput(name: status.name, colorHex: status.colorHex),
      ],
    ),
  );

  static ffi.RepositoryRefView _reference(RepositoryRef repo) =>
      ffi.RepositoryRefView(
        provider: repo.provider,
        owner: repo.owner,
        name: repo.name,
        private: repo.isPrivate,
        origin: repo.origin.name,
      );

  @override
  Future<KnownProjects> listKnownProjects() async {
    final view = await _call(ffi.listKnownProjects);
    return (
      projects: view.projects.map(_project).toList(),
      activeProjectId: view.activeProjectId,
    );
  }

  @override
  Future<void> removeKnownProject(String id) =>
      _call(() => ffi.removeKnownProject(projectId: id));

  @override
  Future<ProjectChange> switchActiveProject(String id) =>
      _change(() => ffi.switchActiveProject(projectId: id));

  @override
  Future<LoadedProjectConfiguration> loadProjectConfiguration(String id) async {
    final view = await _call(() => ffi.loadProjectConfiguration(projectId: id));
    return (
      configuration: _configuration(view.config?.configuration),
      compatibility: _compatibility(view.compatibility),
      currentSchemaVersion: view.currentSchemaVersion,
    );
  }

  @override
  Future<List<AdminRepository>> listAdminRepositories({String? search}) async {
    final result = await _call(() => ffi.listAdminRepositories(search: search));
    return [
      for (final view in result.repositories)
        (
          repository: _repository(view.repository),
          linkedAs: switch (view.linkedAs) {
            ffi.RepositoryRole.specs => RepositoryRole.specs,
            ffi.RepositoryRole.vault => RepositoryRole.vault,
            null => null,
          },
        ),
    ];
  }

  @override
  Future<ProjectChange> linkRepository(
    RepositoryRole role,
    RepositoryAddress address,
  ) => _change(
    () => ffi.linkRepository(role: _role(role), repository: _address(address)),
  );

  @override
  Future<ProjectChange> createRepository(
    RepositoryRole role,
    RepositoryDraft draft,
  ) => _change(() => ffi.createAndLinkRepository(input: _draft(role, draft)));

  @override
  Future<LocalRepository> inspectLocalRepository(String path) async {
    final view = await _call(() => ffi.inspectLocalRepository(localPath: path));
    return (
      isGitRepo: view.isGitRepo,
      hasRemote: view.hasRemote,
      remote: switch ((view.remoteOwner, view.remoteName)) {
        (final String owner, final String name) => RepositoryAddress(
          owner,
          name,
        ),
        _ => null,
      },
      suggestedName: view.suggestedName,
    );
  }

  @override
  Future<ProjectChange> linkLocalRepository(RepositoryRole role, String path) =>
      _change(
        () => ffi.linkLocalRepository(role: _role(role), localPath: path),
      );

  @override
  Future<ProjectChange> publishLocalRepository(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  ) => _change(
    () => ffi.publishAndLinkLocalRepository(
      input: _draft(role, draft),
      localPath: path,
    ),
  );

  @override
  Future<ProjectChange> replaceRepository(
    RepositoryRole role,
    RepositoryAddress? address,
  ) => _change(
    () => ffi.replaceLinkedRepository(
      role: _role(role),
      newRepo: address == null ? null : _address(address),
      confirm: true,
    ),
  );

  @override
  Future<List<RecognizedSubmodule>> rescanSubmodules(String id) async =>
      (await _call(
        () => ffi.rescanSubmodules(projectId: id),
      )).submodules.map(_submodule).toList();

  @override
  Future<List<WorkflowStatus>> defaultWorkflow() async => (await _call(
    ffi.getDefaultUmbrellaWorkflow,
  )).statuses.map(_status).toList();

  @override
  Future<ProjectChange> linkSubmoduleAsVault(
    String id,
    RepositoryAddress address,
  ) => _change(
    () =>
        ffi.linkSubmoduleAsVault(projectId: id, repository: _address(address)),
  );

  @override
  Future<ProjectChange> saveConfiguration(
    String id,
    ProjectConfiguration draft,
  ) => _change(
    () => ffi.saveConfiguration(
      projectId: id,
      draft: ffi.ConfigurationDraft(
        vaultRepository: switch (draft.vaultRepository) {
          final vault? => _reference(vault),
          null => null,
        },
        submodules: [
          for (final module in draft.submodules)
            ffi.RecognizedSubmoduleView(
              name: module.name,
              path: module.path,
              url: module.url,
            ),
        ],
        workflow: [
          for (final status in draft.workflow)
            ffi.WorkflowStatusInput(
              name: status.name,
              colorHex: status.colorHex,
            ),
        ],
      ),
    ),
  );

  static Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AnyhowException catch (error) {
      throw ProjectConfigFailure(userMessage(error));
    }
  }

  static Future<ProjectChange> _change(
    Future<ffi.ProjectConfigView> Function() action,
  ) async {
    final view = await _call(action);
    return (
      project: _project(view.project),
      configuration: _configuration(view.configuration),
      compatibility: _compatibility(view.compatibility),
      localSyncWarning: view.localSyncWarning,
    );
  }

  static KnownProject _project(ffi.KnownProjectView view) => KnownProject(
    id: view.id,
    owner: view.owner,
    name: view.name,
    displayName: view.displayName,
    provider: view.provider,
    localPath: view.localPath,
    isActive: view.isActive,
    lastOpenedAt: view.lastOpenedAt,
  );

  static ProjectConfiguration? _configuration(ffi.ConfigurationView? view) =>
      view == null
      ? null
      : ProjectConfiguration(
          schemaVersion: view.schemaVersion,
          specsRepository: _repository(view.specsRepository),
          vaultRepository: view.vaultRepository == null
              ? null
              : _repository(view.vaultRepository!),
          vault: switch (view.vault) {
            final vault? => (
              location: vault.location,
              submodule: vault.submodule,
              repositoryUrl: vault.repositoryUrl,
            ),
            null => null,
          },
          submodules: view.submodules.map(_submodule).toList(),
          workflow: view.workflow.statuses.map(_status).toList(),
          updatedAt: view.updatedAt,
        );

  static RepositoryRef _repository(ffi.RepositoryRefView view) => RepositoryRef(
    view.owner,
    view.name,
    isPrivate: view.private,
    provider: view.provider,
    origin: RepositoryOrigin.values.byName(view.origin),
  );

  static WorkflowStatus _status(ffi.WorkflowStatusView view) =>
      (name: view.name, order: view.order, colorHex: view.colorHex);

  static RecognizedSubmodule _submodule(ffi.RecognizedSubmoduleView view) =>
      (name: view.name, path: view.path, url: view.url);

  static SchemaCompatibilityStatus _compatibility(
    ffi.SchemaCompatibility status,
  ) => switch (status) {
    ffi.SchemaCompatibility.unconfigured =>
      SchemaCompatibilityStatus.unconfigured,
    ffi.SchemaCompatibility.upToDate => SchemaCompatibilityStatus.upToDate,
    ffi.SchemaCompatibility.needsUpgrade =>
      SchemaCompatibilityStatus.needsUpgrade,
    ffi.SchemaCompatibility.toolOutdated =>
      SchemaCompatibilityStatus.toolOutdated,
  };

  static ffi.RepositoryRole _role(RepositoryRole role) => switch (role) {
    RepositoryRole.specs => ffi.RepositoryRole.specs,
    RepositoryRole.vault => ffi.RepositoryRole.vault,
  };

  static ffi.RepositoryRefInput _address(RepositoryAddress address) =>
      ffi.RepositoryRefInput(owner: address.owner, name: address.name);

  static ffi.CreateRepositoryInput _draft(
    RepositoryRole role,
    RepositoryDraft draft,
  ) => ffi.CreateRepositoryInput(
    role: _role(role),
    owner: draft.address.owner,
    name: draft.address.name,
    private: draft.isPrivate,
  );
}
