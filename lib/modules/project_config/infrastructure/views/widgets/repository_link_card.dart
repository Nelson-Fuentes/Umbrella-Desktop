import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../../../shared/widgets/surface_row.dart';
import '../../../domain/entities/project_configuration.dart';

class RepositoryLinkCard extends StatelessWidget {
  const RepositoryLinkCard({
    super.key,
    this.title,
    this.optional = false,
    this.repository,
    this.knownName,
    this.vault,
    required this.actions,
  });

  final String? title;
  final bool optional;
  final RepositoryRef? repository;
  final String? knownName;
  final VaultLink? vault;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final repo = repository;
    final location = vault?.location == '.'
        ? '. (raíz del repositorio)'
        : vault?.location;
    final vaultRepository = vault?.repositoryUrl ?? repo?.fullName;
    final origin = switch (repo?.origin) {
      RepositoryOrigin.existingRemote => 'existente en GitHub',
      RepositoryOrigin.createdRemote => 'creado en GitHub',
      RepositoryOrigin.publishedFromLocal => 'publicado desde local',
      null => '',
    };
    final row = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: WorkspaceLayout.sectionGap,
      runSpacing: WorkspaceLayout.controlGap,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: WorkspaceLayout.controlGap,
          children: [
            Icon(
              optional ? Icons.inventory_2_outlined : Icons.book_outlined,
              color: context.brand.primary,
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location ??
                        repo?.name ??
                        knownName ??
                        (optional
                            ? 'Sin base de conocimiento vinculada.'
                            : 'Sin vincular'),
                    style: BrandTypography.sectionTitle,
                  ),
                  if (vault case final link?)
                    Text(
                      link.submodule
                          ? ['Submódulo', ?vaultRepository].join(' · ')
                          : 'Carpeta en el repositorio de especificaciones',
                      style: BrandTypography.caption,
                    )
                  else if (repo != null)
                    Text(
                      '${repo.owner} · ${repo.isPrivate ? 'Privado' : 'Público'} · $origin',
                      style: BrandTypography.caption,
                    ),
                ],
              ),
            ),
          ],
        ),
        Wrap(
          spacing: WorkspaceLayout.controlGap,
          runSpacing: WorkspaceLayout.controlGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if ((vault != null || repo != null) && title != null)
              const StatusChip(
                label: 'Vinculado',
                tone: StatusTone.success,
                icon: Icons.check,
              ),
            ...actions,
          ],
        ),
      ],
    );
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.controlGap,
        children: [
          if (title case final heading?)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(heading, style: BrandTypography.sectionTitle),
                if (optional)
                  Text('(opcional)', style: BrandTypography.caption),
              ],
            ),
          if (title != null) SurfaceRow(child: row) else row,
        ],
      ),
    );
  }
}
