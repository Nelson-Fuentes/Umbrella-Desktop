import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/project_list_card.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../app/theme/typography.dart';
import '../../application/services/project_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import '../project_error_diagnostic.dart';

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
    final retryingPreview = _error != null && preview == null;
    return PopScope<Project>(
      canPop: !_submitting,
      child: DialogFrame(
        title: 'Agregar proyecto a Umbrella',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.sectionGap,
          children: [
            if (alreadyAdded)
              const Notice(
                title: 'Este proyecto ya está agregado a Umbrella.',
                tone: StatusTone.warning,
              )
            else
              Text(
                'Confirma que quieres registrar este proyecto de GitHub en Umbrella.',
                style: BrandTypography.body.copyWith(
                  color: context.brand.onSurfaceVariant,
                ),
              ),
            _ProjectSummary(project: project),
            if (_loading)
              const StateCard.loading(title: 'Verificando el proyecto'),
            if (_submitting) const StateCard.loading(title: 'Agregando…'),
            if (_error case final error?)
              Notice(
                title: error,
                message: _errorDetail == null ? null : 'Detalle: $_errorDetail',
              ),
          ],
        ),
        actions: [
          IconAction(
            label: 'Cancelar',
            icon: Icons.close,
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          ),
          FilledButton.icon(
            label: Text(
              _submitting
                  ? 'Agregando…'
                  : retryingPreview
                  ? 'Reintentar'
                  : alreadyAdded
                  ? 'Actualizar listado'
                  : 'Agregar a Umbrella',
            ),
            icon: Icon(
              retryingPreview
                  ? Icons.refresh
                  : alreadyAdded
                  ? Icons.sync
                  : Icons.add,
            ),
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

    return ProjectListCard(
      title: project.title,
      detail: '${project.owner} · $visibility',
      actions: const [],
    );
  }
}
