import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../application/services/project_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../project_error_diagnostic.dart';
import 'widgets/workspace_icon.dart';

class RemoveProjectDialog extends StatefulWidget {
  const RemoveProjectDialog({
    super.key,
    required this.project,
    required this.controller,
    required this.onUnauthenticated,
  });

  final Project project;
  final ProjectController controller;
  final VoidCallback onUnauthenticated;

  @override
  State<RemoveProjectDialog> createState() => _RemoveProjectDialogState();
}

class _RemoveProjectDialogState extends State<RemoveProjectDialog> {
  String? _error;
  String? _errorDetail;
  bool _submitting = false;

  Future<void> _confirm() async {
    if (_submitting) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final project = await widget.controller.removeProject(
        widget.project.nodeId,
        onUnauthenticated: widget.onUnauthenticated,
      );
      if (!mounted) return;
      Navigator.of(context).pop(project);
    } catch (error, stackTrace) {
      final detail = switch (error) {
        ProjectFailureKind.unauthenticated ||
        ProjectFailureKind.notFound => null,
        _ => projectErrorDetail(error, stackTrace),
      };
      if (!mounted) return;
      setState(() {
        _errorDetail = detail;
        _error = switch (error) {
          ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
          ProjectFailureKind.notFound =>
            'No encontramos el proyecto en el registro de Umbrella.',
          _ => 'No pudimos quitar el proyecto. Vuelve a intentarlo.',
        };
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: BrandColors.text,
      backgroundColor: Colors.white,
      side: const BorderSide(color: BrandColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
      minimumSize: Size.zero,
      textStyle: BrandTypography.workspaceLabel(14, weight: 600),
    );

    return PopScope<Project>(
      canPop: !_submitting,
      child: Dialog(
        constraints: const BoxConstraints(maxWidth: 520),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BrandColors.border),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              const _RemoveProjectHeader(),
              _ProjectSummary(project: widget.project),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text:
                          'Este proyecto dejará de aparecer como "agregado" '
                          'y volverá a "pendiente de agregar" en Umbrella. '
                          'El GitHub Project ',
                    ),
                    TextSpan(
                      text: 'no se elimina ni se modifica',
                      style: BrandTypography.workspaceLabel(13, weight: 700),
                    ),
                    const TextSpan(
                      text:
                          ': sigue intacto y accesible en GitHub, con todo '
                          'su historial de issues.',
                    ),
                  ],
                ),
                style: BrandTypography.body.copyWith(
                  fontSize: 13,
                  color: BrandColors.mutedText,
                ),
              ),
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: BrandColors.accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            error,
                            style: BrandTypography.workspaceLabel(13),
                          ),
                          if (_errorDetail case final detail?)
                            Text('Detalle: $detail'),
                        ],
                      ),
                    ),
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton(
                    autofocus: true,
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: buttonStyle,
                    child: const Text('Cancelar'),
                  ),
                  OutlinedButton(
                    onPressed: _submitting ? null : _confirm,
                    style: buttonStyle.copyWith(
                      side: const WidgetStatePropertyAll(
                        BorderSide(color: BrandColors.accent),
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) =>
                            states.contains(WidgetState.hovered) &&
                                !states.contains(WidgetState.disabled)
                            ? Colors.white
                            : BrandColors.accent,
                      ),
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) =>
                            states.contains(WidgetState.hovered) &&
                                !states.contains(WidgetState.disabled)
                            ? BrandColors.accent
                            : Colors.white,
                      ),
                    ),
                    child: Semantics(
                      liveRegion: _submitting,
                      child: Text(
                        _submitting ? 'Quitando…' : 'Quitar de Umbrella',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RemoveProjectHeader extends StatelessWidget {
  const _RemoveProjectHeader();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: [
      Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: BrandColors.accent.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const WorkspaceIcon(
          WorkspaceGlyph.alertCircle,
          size: 20,
          color: BrandColors.accent,
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Quitar proyecto de Umbrella',
                style: BrandTypography.loginTitle.copyWith(
                  fontSize: 21,
                  color: BrandColors.text,
                ),
              ),
            ),
            Text(
              '¿Seguro que quieres quitar este proyecto de Umbrella?',
              style: BrandTypography.body.copyWith(
                color: BrandColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ProjectSummary extends StatelessWidget {
  const _ProjectSummary({required this.project});

  final Project project;

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sept', 'oct', 'nov', 'dic',
  ];

  @override
  Widget build(BuildContext context) {
    final addedAt = project.addedAt?.toLocal();
    final subtitle = addedAt == null
        ? project.owner
        : '${project.owner} · agregado el '
              '${addedAt.day} ${_months[addedAt.month - 1]} ${addedAt.year}';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrandColors.workspaceSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BrandColors.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const WorkspaceIcon(
                WorkspaceGlyph.barChart,
                size: 18,
                color: BrandColors.primary,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    project.title,
                    style: BrandTypography.loginTitle.copyWith(
                      fontSize: 15,
                      color: BrandColors.text,
                    ),
                  ),
                  Text(
                    subtitle,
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
      ),
    );
  }
}
