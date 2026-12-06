import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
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
    final (title, detail, icon, color) = switch (compatibility) {
      SchemaCompatibilityStatus.upToDate => (
        '',
        '',
        Icons.info_outline,
        context.brand.primary,
      ),
      SchemaCompatibilityStatus.unconfigured => (
        'Proyecto sin configurar',
        'Vincula el repositorio de especificaciones para comenzar.',
        Icons.info_outline,
        context.brand.secondary,
      ),
      SchemaCompatibilityStatus.needsUpgrade => (
        'Esta configuración requiere actualización.',
        schemaVersion != null && currentSchemaVersion != null
            ? 'Usa una versión de estructura anterior (v$schemaVersion; vigente v$currentSchemaVersion). Los valores reconocidos siguen disponibles.'
            : 'Usa una versión de estructura anterior. Los valores reconocidos siguen disponibles.',
        Icons.info_outline,
        context.brand.secondary,
      ),
      SchemaCompatibilityStatus.toolOutdated => (
        'Tu versión de Umbrella está desactualizada.',
        'La configuración se muestra en solo lectura; actualiza Umbrella para guardar cambios.',
        Icons.lock_outline,
        context.brand.error,
      ),
    };
    if (compatibility == SchemaCompatibilityStatus.upToDate) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: compatibility == SchemaCompatibilityStatus.toolOutdated
              ? context.brand.errorContainer
              : context.brand.surfaceContainerHighest,
          border: Border.all(
            color: compatibility == SchemaCompatibilityStatus.toolOutdated
                ? context.brand.error
                : context.brand.outline,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: BrandTypography.workspaceLabel(14, weight: 600),
                    ),
                    Text(
                      detail,
                      style: BrandTypography.workspaceLabel(
                        14,
                        color: context.brand.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
