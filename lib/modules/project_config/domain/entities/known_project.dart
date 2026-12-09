class KnownProject {
  const KnownProject({
    required this.id,
    required this.owner,
    required this.name,
    this.displayName,
    this.provider = 'github',
    this.localPath,
    this.isActive = false,
    this.lastOpenedAt,
  });

  final String id;
  final String provider;
  final String owner;
  final String name;
  final String? displayName;
  final String? localPath;
  final bool isActive;
  final String? lastOpenedAt;

  String get title =>
      (displayName?.trim().isNotEmpty ?? false) ? displayName!.trim() : name;

  String get fullName => '$owner/$name';
}

typedef KnownProjects = ({
  List<KnownProject> projects,
  String? activeProjectId,
});
