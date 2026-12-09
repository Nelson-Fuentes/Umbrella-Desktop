import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../application/services/project_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../project_error_diagnostic.dart';

class CreateProjectDialog extends StatefulWidget {
  const CreateProjectDialog({
    super.key,
    required this.controller,
    required this.onUnauthenticated,
    required this.defaultOwner,
  });

  final ProjectController controller;
  final VoidCallback onUnauthenticated;
  final String defaultOwner;

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  late final _owner = TextEditingController(text: widget.defaultOwner);
  final _titleFocus = FocusNode();

  String? _duplicateTitle;
  String? _error;
  String? _errorDetail;
  bool _submitting = false;

  @override
  void dispose() {
    _title.dispose();
    _owner.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_submitting || !_form.currentState!.validate()) return;

    final title = _title.text.trim();
    final owner = _owner.text.trim();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final project = await widget.controller.createProject(
        title,
        owner,
        onUnauthenticated: widget.onUnauthenticated,
      );
      if (!mounted) return;
      Navigator.of(context).pop(project);
    } catch (error, stackTrace) {
      final detail = switch (error) {
        ProjectFailureKind.tituloDuplicado ||
        ProjectFailureKind.sinPermisos ||
        ProjectFailureKind.errorConexion ||
        ProjectFailureKind.notFound ||
        ProjectFailureKind.unauthenticated => null,
        _ => projectErrorDetail(error, stackTrace),
      };
      if (!mounted) return;
      setState(() {
        _submitting = false;
        if (error == ProjectFailureKind.tituloDuplicado) {
          _duplicateTitle = title.toLowerCase();
        } else {
          _error = _errorMessage(error);
          _errorDetail = detail;
        }
      });

      if (error == ProjectFailureKind.tituloDuplicado) {
        _titleFocus.requestFocus();
      }
    }
  }

  String _errorMessage(Object error) => switch (error) {
    ProjectFailureKind.sinPermisos =>
      'No tienes permisos para crear un proyecto para este propietario.',
    ProjectFailureKind.errorConexion =>
      'Se perdió la conexión con GitHub. Comprueba si el proyecto se creó '
          'antes de volver a intentarlo.',
    ProjectFailureKind.notFound => 'No encontramos ese propietario en GitHub.',
    ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
    _ => 'No pudimos completar la creación del proyecto.',
  };

  @override
  Widget build(BuildContext context) {
    return PopScope<Project>(
      canPop: !_submitting,
      child: DialogFrame(
        title: 'Crear proyecto nuevo',
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WorkspaceLayout.sectionGap,
            children: [
              TextFormField(
                controller: _title,
                focusNode: _titleFocus,
                autofocus: true,
                readOnly: _submitting,
                textInputAction: TextInputAction.next,
                style: BrandTypography.workspaceLabel(14),
                decoration: const InputDecoration(labelText: 'Título'),
                forceErrorText:
                    _duplicateTitle != null &&
                        _duplicateTitle == _title.text.trim().toLowerCase()
                    ? 'Ya existe un proyecto con ese título. Elige otro.'
                    : null,
                onChanged: (_) {
                  if (_duplicateTitle != null) setState(() {});
                },
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Ingresa un título.' : null,
              ),
              TextFormField(
                controller: _owner,
                readOnly: _submitting,
                textInputAction: TextInputAction.done,
                style: BrandTypography.workspaceLabel(14),
                decoration: const InputDecoration(
                  labelText: 'Propietario',
                  hintText: 'Login exacto de GitHub (usuario u organización)',
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Ingresa el propietario.'
                    : null,
                onFieldSubmitted: (_) => _confirm(),
              ),
              const Notice(
                tone: StatusTone.neutral,
                title:
                    'El proyecto se crea directamente en GitHub y '
                    'se agrega a Umbrella al guardar la configuración.',
              ),
              if (_submitting) const StateCard.loading(title: 'Creando…'),
              if (_error case final error?)
                Notice(
                  title: error,
                  message: _errorDetail == null
                      ? null
                      : 'Detalle: $_errorDetail',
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
          Tooltip(
            message: 'Crear',
            excludeFromSemantics: true,
            child: FilledButton.icon(
              icon: const Icon(Icons.check),
              label: Text(_submitting ? 'Creando…' : 'Crear'),
              onPressed: _submitting ? null : _confirm,
            ),
          ),
        ],
      ),
    );
  }
}
