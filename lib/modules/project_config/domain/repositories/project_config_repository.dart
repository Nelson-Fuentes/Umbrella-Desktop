import '../../../../shared/errors/user_facing_failure.dart';

import '../entities/known_project.dart';
import '../entities/project_configuration.dart';
import '../enums/schema_compatibility_status.dart';

typedef ProjectChange = ({
  KnownProject project,
  ProjectConfiguration? configuration,
  SchemaCompatibilityStatus compatibility,
  String? localSyncWarning,
});

typedef RepositoryClone = ({
  Future<String> result,
  void Function() cancel,
  int Function() progress,
  String? Function() submoduleFailure,
  void Function() skipSubmodule,
});

class ProjectConfigFailure implements UserFacingFailure {
  const ProjectConfigFailure(this.message);

  @override
  final String message;

  @override
  String toString() => message;
}

abstract interface class ProjectConfigRepository {
  Future<String?> lastCloneParent();
  Future<List<RecognizedSubmodule>> previewLocalSubmodules(String path);
  Future<String?> inspectCloneDestination(
    RepositoryAddress specs,
    String parent,
    String folder,
  );
  RepositoryClone cloneSpecs(
    RepositoryAddress specs,
    String parent,
    String folder, {
    required bool submodules,
    bool reuseExisting = false,
  });
  Future<KnownProjects> listKnownProjects();
  Future<void> removeKnownProject(String id);
  Future<ProjectChange> switchActiveProject(String id);
  Future<LoadedProjectConfiguration> loadProjectConfiguration(String id);
  Future<List<AdminRepository>> listAdminRepositories({String? search});
  Future<List<String>> listDestinationOwners();
  Future<RepositoryRef> createSetupRepository(
    RepositoryRole role,
    RepositoryDraft draft,
  );
  Future<RepositoryRef> publishSetupRepository(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  );
  Future<ProjectConfiguration> previewSetup(RepositoryAddress specs);
  Future<ProjectChange> confirmSetup(
    ProjectConfiguration draft,
    String? localPath, {
    String? githubProjectNodeId,
  });
  Future<ProjectChange> linkRepository(
    RepositoryRole role,
    RepositoryAddress address,
  );
  Future<ProjectChange> createRepository(
    RepositoryRole role,
    RepositoryDraft draft,
  );
  Future<LocalRepository> inspectLocalRepository(String path);
  Future<ProjectChange> linkLocalRepository(RepositoryRole role, String path);
  Future<ProjectChange> publishLocalRepository(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  );
  Future<ProjectChange> replaceRepository(
    RepositoryRole role,
    RepositoryAddress? address,
  );
  Future<List<RecognizedSubmodule>> rescanSubmodules(String id);
  Future<List<WorkflowStatus>> defaultWorkflow();
  Future<ProjectChange> linkSubmoduleAsVault(
    String id,
    RepositoryAddress address,
  );
  Future<ProjectChange> saveConfiguration(
    String id,
    ProjectConfiguration draft,
  );
}
