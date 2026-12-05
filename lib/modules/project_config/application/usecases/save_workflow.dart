import '../../domain/entities/project_configuration.dart';

class SaveWorkflow {
  static String? validationError(List<WorkflowStatus> statuses) {
    if (statuses.isEmpty) return 'El workflow necesita al menos un estado.';
    final names = <String>{};
    for (final status in statuses) {
      final name = status.name.trim().toLowerCase();
      if (name.isEmpty) return 'Cada estado necesita un nombre.';
      if (!names.add(name)) {
        return 'Hay nombres de estado repetidos.';
      }
    }
    return null;
  }
}
