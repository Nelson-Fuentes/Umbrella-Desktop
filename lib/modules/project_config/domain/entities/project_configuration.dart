import '../enums/schema_compatibility_status.dart';

enum RepositoryRole { specs, vault }

enum RepositoryOrigin { existingRemote, createdRemote, publishedFromLocal }

class RepositoryAddress {
  const RepositoryAddress(this.owner, this.name);
  final String owner;
  final String name;

  String get fullName => '$owner/$name';

  bool matches(RepositoryAddress? other) =>
      fullName.toLowerCase() == other?.fullName.toLowerCase();
}

class RepositoryRef extends RepositoryAddress {
  const RepositoryRef(
    super.owner,
    super.name, {
    required this.isPrivate,
    this.provider = 'github',
    this.origin = RepositoryOrigin.existingRemote,
  });

  final bool isPrivate;
  final String provider;
  final RepositoryOrigin origin;
}

typedef AdminRepository = ({
  RepositoryRef repository,
  RepositoryRole? linkedAs,
});
typedef RepositoryDraft = ({RepositoryAddress address, bool isPrivate});

typedef LocalRepository = ({
  bool isGitRepo,
  bool hasRemote,
  RepositoryAddress? remote,
  String suggestedName,
});

typedef RecognizedSubmodule = ({String name, String path, String? url});

extension SubmoduleRepository on RecognizedSubmodule {
  RepositoryAddress? githubRepository(RepositoryAddress specs) {
    final remote = url?.trim();
    if (remote == null || remote.isEmpty) return null;
    final scp = RegExp(
      r'^(?:[^@/]+@)?github\.com:(.+)$',
      caseSensitive: false,
    ).firstMatch(remote);
    final parsed = Uri.tryParse(
      scp == null ? remote : 'ssh://github.com/${scp.group(1)}',
    );
    if (parsed == null) return null;
    final uri = remote.startsWith('./') || remote.startsWith('../')
        ? Uri.https('github.com', '/${specs.fullName}/').resolveUri(parsed)
        : parsed;
    if (uri.host.toLowerCase() != 'github.com' ||
        !const ['http', 'https', 'ssh', 'git'].contains(uri.scheme)) {
      return null;
    }
    final segments = uri.pathSegments.where((part) => part.isNotEmpty).toList();
    if (segments.length != 2) return null;
    final name = segments.last.replaceFirst(
      RegExp(r'\.git$', caseSensitive: false),
      '',
    );
    if (name.isEmpty ||
        !segments.every((part) => RegExp(r'^[\w.-]+$').hasMatch(part))) {
      return null;
    }
    return RepositoryAddress(segments.first, name);
  }
}

typedef WorkflowStatus = ({String name, int order, String? colorHex});

typedef VaultLink = ({String location, bool submodule, String? repositoryUrl});

class ProjectConfiguration {
  const ProjectConfiguration({
    required this.schemaVersion,
    required this.specsRepository,
    this.vaultRepository,
    this.vault,
    this.submodules = const [],
    this.workflow = const [],
    this.updatedAt,
  });

  final int schemaVersion;
  final RepositoryRef specsRepository;
  final RepositoryRef? vaultRepository;
  final VaultLink? vault;
  final List<RecognizedSubmodule> submodules;
  final List<WorkflowStatus> workflow;
  final String? updatedAt;

  ProjectConfiguration edit({
    required RepositoryRef? vaultRepository,
    List<RecognizedSubmodule>? submodules,
    List<WorkflowStatus>? workflow,
  }) => ProjectConfiguration(
    schemaVersion: schemaVersion,
    specsRepository: specsRepository,
    vaultRepository: vaultRepository,
    vault: vault,
    submodules: submodules ?? this.submodules,
    workflow: workflow ?? this.workflow,
    updatedAt: updatedAt,
  );
}

typedef LoadedProjectConfiguration = ({
  ProjectConfiguration? configuration,
  SchemaCompatibilityStatus compatibility,
  int currentSchemaVersion,
});
