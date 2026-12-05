import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../application/services/project_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../project_error_diagnostic.dart';
import 'widgets/workspace_icon.dart';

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
    ProjectFailureKind.notFound =>
      'No encontramos ese propietario en GitHub.',
    ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
    _ => 'No pudimos completar la creación del proyecto.',
  };

  InputDecoration _fieldDecoration(String label, {String? hint}) {
    final radius = BorderRadius.circular(10);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: BrandTypography.workspaceLabel(
        14,
        color: BrandColors.mutedText,
      ),
      filled: true,
      fillColor: BrandColors.workspaceSurface,
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BrandColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: BrandColors.primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: BrandColors.border),
        ),
        title: Semantics(
          header: true,
          child: Text(
            'Crear proyecto nuevo',
            style: BrandTypography.loginTitle.copyWith(color: BrandColors.text),
          ),
        ),
        content: SizedBox(
          width: 512,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                TextFormField(
                  controller: _title,
                  focusNode: _titleFocus,
                  autofocus: true,
                  readOnly: _submitting,
                  textInputAction: TextInputAction.next,
                  style: BrandTypography.workspaceLabel(14),
                  decoration: _fieldDecoration('Título'),
                  forceErrorText:
                      _duplicateTitle != null &&
                          _duplicateTitle == _title.text.trim().toLowerCase()
                      ? 'Ya existe un proyecto con ese título. Elige otro.'
                      : null,
                  onChanged: (_) {
                    if (_duplicateTitle != null) setState(() {});
                  },
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Ingresa un título.'
                      : null,
                ),
                TextFormField(
                  controller: _owner,
                  readOnly: _submitting,
                  textInputAction: TextInputAction.done,
                  style: BrandTypography.workspaceLabel(14),
                  decoration: _fieldDecoration(
                    'Propietario',
                    hint: 'Login exacto de GitHub (usuario u organización)',
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Ingresa el propietario.'
                      : null,
                  onFieldSubmitted: (_) => _confirm(),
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
                            'El proyecto se crea directamente en GitHub y '
                            'se agrega a Umbrella al guardar la configuración.',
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
            onPressed: _submitting ? null : _confirm,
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
              child: Text(_submitting ? 'Creando…' : 'Crear'),
            ),
          ),
        ],
      ),
    );
  }
}
