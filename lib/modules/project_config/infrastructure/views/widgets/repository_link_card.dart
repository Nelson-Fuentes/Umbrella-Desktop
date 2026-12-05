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
    required this.actions,
  });

  final String? title;
  final bool optional;
  final RepositoryRef? repository;
  final String? knownName;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final repo = repository;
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
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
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
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: BrandColors.primary.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        optional
                            ? Icons.inventory_2_outlined
                            : Icons.book_outlined,
                        size: 20,
                        color: BrandColors.primary,
                      ),
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            repo?.name ?? knownName ?? 'Sin vincular',
                            style: BrandTypography.sectionTitle,
                          ),
                          if (repo != null)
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
                    if (repo != null && title != null)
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
