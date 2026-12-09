import 'project.dart';

class ProjectGroup {
  const ProjectGroup(
    this.id,
    this.name,
    this.projects, {
    this.ungrouped = false,
  });

  final String id;
  final String name;
  final List<Project> projects;
  final bool ungrouped;
}
