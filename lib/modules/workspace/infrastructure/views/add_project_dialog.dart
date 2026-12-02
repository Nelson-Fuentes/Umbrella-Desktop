import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../application/services/project_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import '../project_error_diagnostic.dart';
import 'widgets/config_checklist_item.dart';
import 'widgets/workspace_icon.dart';

class AddProjectDialog extends StatefulWidget {
  const AddProjectDialog({
    super.key,
    required this.project,
    required this.controller,
    required this.onUnauthenticated,
  });

  final Project project;
  final ProjectController controller;
  final VoidCallback onUnauthenticated;

  @override
  State<AddProjectDialog> createState() => _AddProjectDialogState();
}

class _AddProjectDialogState extends State<AddProjectDialog> {
  AddProjectPreview? _preview;
  String? _error;
  String? _errorDetail;
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final preview = await widget.controller.previewAddProject(
        widget.project.nodeId,
        onUnauthenticated: widget.onUnauthenticated,
      );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loading = false;
      });
    } catch (error, stackTrace) {
      final detail = _unexpectedDetail(error, stackTrace);
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _errorDetail = detail;
        _loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    if (_submitting || _preview == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final project = await widget.controller.addProject(
        widget.project.nodeId,
        onUnauthenticated: widget.onUnauthenticated,
      );
      if (!mounted) return;
      Navigator.of(context).pop(project);
    } catch (error, stackTrace) {
      final detail = _unexpectedDetail(error, stackTrace);
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _errorDetail = detail;
        _submitting = false;
      });
    }
  }

  String? _unexpectedDetail(Object error, StackTrace stackTrace) =>
      switch (error) {
        ProjectFailureKind.sinPermisos ||
        ProjectFailureKind.errorConexion ||
        ProjectFailureKind.notFound ||
        ProjectFailureKind.unauthenticated => null,
        _ => projectErrorDetail(error, stackTrace),
      };

  String _errorMessage(Object error) => switch (error) {
    ProjectFailureKind.sinPermisos =>
      'No tienes permisos suficientes para configurar este proyecto en GitHub.',
    ProjectFailureKind.errorConexion =>
      'Se perdió la conexión con GitHub. Vuelve a intentarlo.',
    ProjectFailureKind.notFound => 'El proyecto ya no está disponible en GitHub.',
    ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
    _ => _preview == null
        ? 'No pudimos cargar la configuración del proyecto.'
        : 'No pudimos agregar el proyecto. Vuelve a intentarlo.',
  };

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final alreadyAdded = preview?.project.status == ProjectStatus.agregado;
    final project = preview?.project ?? widget.project;
    final radius = BorderRadius.circular(14);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );

    return PopScope<Project>(
      canPop: !_submitting,
      child: AlertDialog(
        scrollable: true,
        constraints: const BoxConstraints(maxWidth: 560),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: BrandColors.border),
        ),
        title: Semantics(
          header: true,
          child: Text(
            'Agregar proyecto a Umbrella',
            style: BrandTypography.loginTitle.copyWith(color: BrandColors.text),
          ),
        ),
        content: SizedBox(
          width: 512,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(
                alreadyAdded
                    ? 'Este proyecto ya está agregado a Umbrella.'
                    : 'Revisa la configuración de Umbrella antes de agregar '
                          'este proyecto de GitHub.',
                style: BrandTypography.body.copyWith(
                  color: BrandColors.mutedText,
                ),
              ),
              _ProjectSummary(project: project),
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(
                    color: BrandColors.primary,
                    semanticsLabel: 'Cargando la configuración del proyecto',
                  ),
                ),
              if (preview != null && !alreadyAdded) ...[
                Semantics(
                  header: true,
                  child: Text(
                    'Configuración de Umbrella',
                    style: BrandTypography.workspaceLabel(14, weight: 600),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    for (final item in preview.configItems)
                      ConfigChecklistItem(item: item),
                  ],
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: BrandColors.workspaceSurface,
                    border: Border.all(color: BrandColors.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const WorkspaceIcon(
                          WorkspaceGlyph.info,
                          size: 16,
                          color: BrandColors.primary,
                        ),
                        Expanded(
                          child: Text(
                            'Solo se aplicará la configuración faltante. '
                            'Se conservará la configuración existente.',
                            style: BrandTypography.workspaceLabel(
                              13,
                              color: BrandColors.mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: BrandColors.accent.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            error,
                            style: BrandTypography.workspaceLabel(
                              13,
                              color: BrandColors.text,
                            ),
                          ),
                          if (_errorDetail case final detail?)
                            Text('Detalle: $detail'),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              foregroundColor: BrandColors.text,
              side: const BorderSide(color: BrandColors.border),
              shape: buttonShape,
              textStyle: BrandTypography.workspaceLabel(14, weight: 600),
            ),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _loading || _submitting
                ? null
                : preview == null
                    ? _loadPreview
                    : _confirm,
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(buttonShape),
              textStyle: WidgetStatePropertyAll(
                BrandTypography.workspaceLabel(14, weight: 600),
              ),
              foregroundColor: const WidgetStatePropertyAll(Colors.white),
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return BrandColors.primary.withValues(alpha: .55);
                }
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.focused)) {
                  return BrandColors.primaryHover;
                }
                return BrandColors.primary;
              }),
            ),
            child: Semantics(
              liveRegion: _submitting,
              child: Text(
                _submitting
                    ? 'Agregando…'
                    : _error != null && preview == null
                        ? 'Reintentar'
                        : alreadyAdded
                            ? 'Actualizar listado'
                            : 'Agregar a Umbrella',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectSummary extends StatelessWidget {
  const _ProjectSummary({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final visibility = switch (project.visibility) {
      ProjectVisibility.publico => 'Público',
      ProjectVisibility.privado => 'Privado',
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrandColors.workspaceSurface,
        border: Border.all(color: BrandColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BrandColors.primary.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const WorkspaceIcon(
                WorkspaceGlyph.barChart,
                size: 20,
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
                      fontSize: 16,
                      color: BrandColors.text,
                    ),
                  ),
                  Text(
                    '${project.owner} · $visibility',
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
