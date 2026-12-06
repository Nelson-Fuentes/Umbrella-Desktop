import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../app/theme/typography.dart';
import '../../application/services/project_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import '../project_error_diagnostic.dart';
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
  Project? _preview;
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
      'Necesitas permisos de administración en GitHub para agregar este proyecto.',
    ProjectFailureKind.errorConexion =>
      'Se perdió la conexión con GitHub. Vuelve a intentarlo.',
    ProjectFailureKind.notFound =>
      'El proyecto ya no está disponible en GitHub.',
    ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
    _ =>
      _preview == null
          ? 'No pudimos verificar el proyecto.'
          : 'No pudimos agregar el proyecto. Vuelve a intentarlo.',
  };

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final alreadyAdded = preview?.status == ProjectStatus.agregado;
    final project = preview ?? widget.project;
    return PopScope<Project>(
      canPop: !_submitting,
      child: AlertDialog(
        scrollable: true,
        constraints: const BoxConstraints(maxWidth: 560),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        title: Semantics(
          header: true,
          child: Text(
            'Agregar proyecto a Umbrella',
            style: BrandTypography.loginTitle.copyWith(
              color: context.brand.onSurface,
            ),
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
                    : 'Confirma que quieres registrar este proyecto de GitHub en Umbrella.',
                style: BrandTypography.body.copyWith(
                  color: context.brand.onSurfaceVariant,
                ),
              ),
              _ProjectSummary(project: project),
              if (_loading)
                Center(
                  child: CircularProgressIndicator(
                    color: context.brand.primary,
                    semanticsLabel: 'Verificando el proyecto',
                  ),
                ),
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.brand.error.withValues(alpha: .10),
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
                              color: context.brand.onSurface,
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
          IconAction(
            label: 'Cancelar',
            icon: Icons.close,
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          ),
          IconAction(
            label: _submitting
                ? 'Agregando…'
                : _error != null && preview == null
                ? 'Reintentar'
                : alreadyAdded
                ? 'Actualizar listado'
                : 'Agregar a Umbrella',
            icon: _error != null && preview == null
                ? Icons.refresh
                : alreadyAdded
                ? Icons.sync
                : Icons.add,
            filled: true,
            onPressed: _loading || _submitting
                ? null
                : preview == null
                ? _loadPreview
                : _confirm,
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
        color: context.brand.surfaceContainerHighest,
        border: Border.all(color: context.brand.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            WorkspaceIcon(
              WorkspaceGlyph.barChart,
              size: 20,
              color: context.brand.primary,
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
                      color: context.brand.onSurface,
                    ),
                  ),
                  Text(
                    '${project.owner} · $visibility',
                    style: BrandTypography.workspaceLabel(
                      13,
                      color: context.brand.onSurfaceVariant,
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
