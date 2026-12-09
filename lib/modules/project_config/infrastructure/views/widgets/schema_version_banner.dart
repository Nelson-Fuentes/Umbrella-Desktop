import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../domain/enums/schema_compatibility_status.dart';

class SchemaVersionBanner extends StatelessWidget {
  const SchemaVersionBanner({
    super.key,
    required this.compatibility,
    this.schemaVersion,
    this.currentSchemaVersion,
  });

  final SchemaCompatibilityStatus compatibility;
  final int? schemaVersion;
  final int? currentSchemaVersion;

  @override
  Widget build(BuildContext context) {
    final (title, detail, tone) = switch (compatibility) {
      SchemaCompatibilityStatus.upToDate => ('', '', StatusTone.neutral),
      SchemaCompatibilityStatus.unconfigured => (
        'Proyecto sin configurar',
        'Vincula el repositorio de especificaciones para comenzar.',
        StatusTone.warning,
      ),
      SchemaCompatibilityStatus.needsUpgrade => (
        'Esta configuración requiere actualización.',
        schemaVersion != null && currentSchemaVersion != null
            ? 'Usa una versión de estructura anterior (v$schemaVersion; vigente v$currentSchemaVersion). Los valores reconocidos siguen disponibles.'
            : 'Usa una versión de estructura anterior. Los valores reconocidos siguen disponibles.',
        StatusTone.warning,
      ),
      SchemaCompatibilityStatus.toolOutdated => (
        'Tu versión de Umbrella está desactualizada.',
        'La configuración se muestra en solo lectura; actualiza Umbrella para guardar cambios.',
        StatusTone.error,
      ),
    };
    if (compatibility == SchemaCompatibilityStatus.upToDate) {
      return const SizedBox.shrink();
    }
    return Notice(title: title, message: detail, tone: tone);
  }
}
