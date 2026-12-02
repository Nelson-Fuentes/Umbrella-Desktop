import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/enums/availability.dart';
import '../../../domain/enums/project_status.dart';
import 'status_pill.dart';
import 'workspace_icon.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    this.wasPreviouslyRemoved = false,
    this.onAdd,
    this.onRemove,
  });

  final Project project;
  final bool wasPreviouslyRemoved;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sept', 'oct', 'nov', 'dic',
  ];

  Future<void> _openGitHub(BuildContext context) async {
    final uri = Uri.tryParse(project.htmlUrl);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      } on Exception {
        // Show the same feedback if the platform cannot open the URL.
      }
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No pudimos abrir el proyecto en GitHub')),
    );
  }

  String _metadata({required bool added, required bool unavailable}) {
    final visibility = switch (project.visibility) {
      ProjectVisibility.publico => 'Público',
      ProjectVisibility.privado => 'Privado',
    };
    final date = project.addedAt?.toLocal();

    return [
      project.owner,
      visibility,
      if (added && date != null)
        'agregado el ${date.day} ${_months[date.month - 1]} ${date.year}',
      if (!added) 'admin',
      if (unavailable) 'ya no se encuentra en GitHub',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final added = project.status == ProjectStatus.agregado;
    final unavailable =
        added && project.availability == Availability.noDisponible;
    final iconColor = unavailable ? BrandColors.accent : BrandColors.primary;

    return Opacity(
      opacity: unavailable ? .6 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: unavailable ? BrandColors.workspaceSurface : Colors.white,
          border: Border.all(color: BrandColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: LayoutBuilder(
            builder: (_, constraints) => SizedBox(
              width: constraints.maxWidth,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: iconColor.withValues(
                            alpha: unavailable ? .10 : .14,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: WorkspaceIcon(
                          unavailable
                              ? WorkspaceGlyph.alertCircle
                              : WorkspaceGlyph.barChart,
                          size: 20,
                          color: iconColor,
                        ),
                      ),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    project.title,
                                    style: BrandTypography.loginTitle.copyWith(
                                      fontSize: 16,
                                      color: unavailable
                                          ? BrandColors.mutedText
                                          : BrandColors.text,
                                    ),
                                  ),
                                ),
                                if (!unavailable)
                                  _GitHubLink(
                                    projectTitle: project.title,
                                    onPressed: () => _openGitHub(context),
                                  ),
                                if (!added && wasPreviouslyRemoved)
                                  const _PreviouslyRemovedBadge(),
                              ],
                            ),
                            Text(
                              _metadata(added: added, unavailable: unavailable),
                              style: BrandTypography.workspaceLabel(
                                13,
                                color: BrandColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (unavailable)
                    const StatusPill()
                  else if (added)
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const StatusPill(status: ProjectPillStatus.added),
                        _RemoveProjectButton(onPressed: onRemove),
                      ],
                    )
                  else
                    _AddProjectButton(onPressed: onAdd),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddProjectButton extends StatelessWidget {
  const _AddProjectButton({required this.onPressed});

  final VoidCallback? onPressed;

  static const _label = 'Agregar a Umbrella';

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        fixedSize: const WidgetStatePropertyAll(Size.square(40)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BrandColors.primary.withValues(alpha: .55);
          }
          return states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused)
              ? BrandColors.primaryHover
              : BrandColors.primary;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      child: Semantics(
        label: _label,
        child: const WorkspaceIcon(
          WorkspaceGlyph.add,
          size: 20,
          color: Colors.white,
        ),
      ),
    );

    return Tooltip(
      message: onPressed == null ? 'Próximamente' : _label,
      excludeFromSemantics: true,
      child: button,
    );
  }
}

class _GitHubLink extends StatelessWidget {
  const _GitHubLink({
    required this.projectTitle,
    required this.onPressed,
  });

  final String projectTitle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Abrir $projectTitle en GitHub',
    child: TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused)
              ? BrandColors.primary
              : BrandColors.mutedText,
        ),
      ),
      child: Builder(
        builder: (context) => WorkspaceIcon(
          WorkspaceGlyph.externalLink,
          size: 13,
          color: DefaultTextStyle.of(context).style.color ??
              BrandColors.mutedText,
        ),
      ),
    ),
  );
}

class _PreviouslyRemovedBadge extends StatelessWidget {
  const _PreviouslyRemovedBadge();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: BrandColors.mutedText.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(
        'Agregado antes · quitado',
        style: BrandTypography.workspaceLabel(
          11,
          weight: 600,
          color: BrandColors.mutedText,
        ),
      ),
    ),
  );
}

class _RemoveProjectButton extends StatelessWidget {
  const _RemoveProjectButton({required this.onPressed});

  final VoidCallback? onPressed;

  static const _label = 'Quitar';

  bool _highlighted(Set<WidgetState> states) =>
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused);

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        fixedSize: const WidgetStatePropertyAll(Size.square(40)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => _highlighted(states)
              ? BrandColors.accent
              : BrandColors.mutedText,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: _highlighted(states)
                ? BrandColors.accent
                : BrandColors.border,
          ),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      child: Semantics(
        label: _label,
        child: Builder(
          builder: (context) => WorkspaceIcon(
            WorkspaceGlyph.trash,
            size: 18,
            color: DefaultTextStyle.of(context).style.color ??
                BrandColors.mutedText,
          ),
        ),
      ),
    );

    return Tooltip(
      message: onPressed == null ? 'Próximamente' : _label,
      excludeFromSemantics: true,
      child: button,
    );
  }
}
