import '../enums/project_status.dart';

class Project {
  const Project(
    this.id,
    this.name,
    this.description,
    this.lastActivity,
    this.status,
  );

  final String id;
  final String name;
  final String description;
  final DateTime lastActivity;
  final ProjectStatus status;
}
