import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/project_configuration.dart';
import 'config_pill.dart';
import 'project_config_card.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (title case final heading?)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(heading, style: BrandTypography.sectionTitle),
              if (optional) Text('opcional', style: BrandTypography.caption),
            ],
          ),
        ProjectConfigCard(
          child: Padding(
            padding: WorkspaceLayout.listPadding,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 14,
                  children: [
                    Icon(
                      optional
                          ? Icons.inventory_2_outlined
                          : Icons.book_outlined,
                      size: 20,
                      color: context.brand.primary,
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location ?? repo?.name ?? knownName ?? 'Sin vincular',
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
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if ((vault != null || repo != null) && title != null)
                      const ConfigPill('Vinculado'),
                    ...actions,
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
