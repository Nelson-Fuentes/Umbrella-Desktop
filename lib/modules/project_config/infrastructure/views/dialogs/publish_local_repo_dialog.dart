import '../../../../../shared/errors/user_message.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../domain/entities/project_configuration.dart';

class PublishLocalRepoDialog extends StatelessWidget {
  const PublishLocalRepoDialog({
    super.key,
    required this.loadOwners,
    required this.suggestedName,
    required this.path,
    this.linkImmediately = true,
  });

  final Future<List<String>> Function() loadOwners;
  final String suggestedName;
  final String path;
  final bool linkImmediately;

  @override
  Widget build(BuildContext context) => RepositoryDraftDialog(
    title: 'Publicar en GitHub',
    confirmLabel: linkImmediately
        ? 'Publicar y vincular'
        : 'Publicar repositorio',
    loadOwners: loadOwners,
    suggestedName: suggestedName,
    description: linkImmediately
        ? 'Se creará el repositorio remoto y se subirá el historial de esta carpeta.'
        : 'Se publicará el historial ahora. La carpeta se vinculará al guardar la configuración.',
    path: path,
  );
}

class RepositoryDraftDialog extends StatefulWidget {
  const RepositoryDraftDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.loadOwners,
    this.suggestedName = '',
    this.description,
    this.path,
    this.submit,
  });

  final String title;
  final String confirmLabel;
  final Future<List<String>> Function() loadOwners;
  final String suggestedName;
  final String? description;
  final String? path;
  final Future<String?> Function(BuildContext, RepositoryDraft)? submit;

  @override
  State<RepositoryDraftDialog> createState() => _RepositoryDraftDialogState();
}

class _RepositoryDraftDialogState extends State<RepositoryDraftDialog> {
  final _form = GlobalKey<FormState>();
  late Future<List<String>> _owners = widget.loadOwners();
  String? _selectedOwner;
  late final _name = TextEditingController(text: widget.suggestedName);
  bool _private = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
    future: _owners,
    builder: (context, snapshot) {
      final owners = snapshot.connectionState == ConnectionState.done
          ? snapshot.data
          : null;
      final owner = _selectedOwner ?? owners?.firstOrNull;
      return PopScope(
        canPop: !_busy,
        child: DialogFrame(
          title: widget.title,
          content: SizedBox(
            width: 420,
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  if (widget.description case final description?)
                    Text(description),
                  if (widget.path case final path?) SelectableText(path),
                  if (snapshot.connectionState != ConnectionState.done)
                    const StateCard.loading(
                      title: 'Cargando propietarios…',
                      compact: true,
                    )
                  else if (owner == null)
                    Notice(
                      title: snapshot.hasError
                          ? userMessage(snapshot.error!)
                          : 'No hay propietarios disponibles.',
                      tone: snapshot.hasError
                          ? StatusTone.error
                          : StatusTone.warning,
                      actions: [
                        IconAction(
                          label: 'Reintentar',
                          icon: Icons.refresh,
                          onPressed: () => setState(() {
                            _selectedOwner = null;
                            _owners = widget.loadOwners();
                          }),
                        ),
                      ],
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: owner,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Propietario (cuenta u organización)',
                      ),
                      items: [
                        for (final (index, login) in owners!.indexed)
                          DropdownMenuItem(
                            value: login,
                            child: Text(
                              index == 0 ? '$login (tu cuenta)' : login,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _selectedOwner = value),
                    ),
                  TextFormField(
                    controller: _name,
                    enabled: !_busy,
                    validator: _required,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del repositorio',
                    ),
                  ),
                  const Text('Visibilidad'),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Privado')),
                      ButtonSegment(value: false, label: Text('Público')),
                    ],
                    selected: {_private},
                    onSelectionChanged: _busy
                        ? null
                        : (values) => setState(() => _private = values.single),
                  ),
                  if (_busy)
                    const StateCard.loading(
                      title: 'Procesando repositorio…',
                      compact: true,
                    ),
                  if (_error case final error?) Notice(title: error),
                ],
              ),
            ),
          ),
          actions: [
            IconAction(
              label: 'Cancelar',
              icon: Icons.close,
              onPressed: _busy ? null : () => Navigator.pop(context),
            ),
            IconAction(
              label: widget.confirmLabel,
              icon: Icons.check,
              filled: true,
              onPressed: _busy || owner == null
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      final RepositoryDraft draft = (
                        address: RepositoryAddress(owner, _name.text.trim()),
                        isPrivate: _private,
                      );
                      final submit = widget.submit;
                      if (submit == null) {
                        Navigator.pop(context, draft);
                        return;
                      }
                      setState(() {
                        _busy = true;
                        _error = null;
                      });
                      final result = await submit(context, draft);
                      if (!context.mounted) return;
                      if (result == '') {
                        Navigator.pop(context, true);
                      } else {
                        setState(() {
                          _busy = false;
                          _error = result;
                        });
                      }
                    },
            ),
          ],
        ),
      );
    },
  );
}
