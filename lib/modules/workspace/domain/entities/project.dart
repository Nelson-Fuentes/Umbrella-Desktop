import '../enums/availability.dart';
import '../enums/project_status.dart';

enum ProjectVisibility { publico, privado }

class Project {
  const Project(
    this.nodeId,
    this.title,
    this.description,
    this.lastActivity,
    this.status, {
    required this.owner,
    required this.number,
    required this.visibility,
    required this.htmlUrl,
    required this.availability,
    this.addedAt,
  });

  final String nodeId;
  final String title;
  final String owner;
  final int number;
  final ProjectVisibility visibility;
  final String htmlUrl;
  final ProjectStatus status;
  final Availability availability;
  final DateTime? addedAt;
  final String description;
  final DateTime lastActivity;

  String get id => nodeId;
  String get name => title;
}
