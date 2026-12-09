import '../../../../../shared/errors/user_message.dart';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../domain/entities/project_configuration.dart';

class LocalRepositoryDialog extends StatefulWidget {
  const LocalRepositoryDialog({
    super.key,
    required this.inspect,
    this.pickDirectory,
  });

  final Future<String?> Function()? pickDirectory;
  final Future<LocalRepository> Function(String path) inspect;

  @override
  State<LocalRepositoryDialog> createState() => _LocalRepositoryDialogState();
}

class _LocalRepositoryDialogState extends State<LocalRepositoryDialog> {
  final _path = TextEditingController();
  bool _busy = false;
  bool _picking = false;
  String? _error;
  LocalRepository? _result;

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _pickDirectory() async {
    setState(() => _picking = true);
    try {
      final pickDirectory =
          widget.pickDirectory ?? FilePicker.platform.getDirectoryPath;
      final path = await pickDirectory();
      if (!mounted || path == null) return;
      if (_path.text == path) return;
      _path.text = path;
      setState(() {
        _error = null;
        _result = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo abrir el selector de carpetas.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
    if (mounted) await _inspect();
  }

  Future<void> _inspect() async {
    final path = _path.text.trim();
    if (_busy || _picking) return;
    if (path.isEmpty) {
      setState(() => _error = 'Introduce la ruta de una carpeta local.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final repository = await widget.inspect(path);
      if (!mounted) return;
      if (!repository.isGitRepo) {
        setState(() => _error = 'La carpeta no es un repositorio git.');
      } else if (repository.hasRemote && repository.remote == null) {
        setState(
          () => _error =
              'El remoto configurado debe ser un repositorio de GitHub.',
        );
      } else {
        setState(() => _result = repository);
      }
    } catch (error) {
      if (mounted) setState(() => _error = userMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DialogFrame(
    title: 'Vincular carpeta local',
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const Text('La carpeta debe ser un repositorio git.'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: TextField(
                  controller: _path,
                  enabled: !_busy && !_picking,
                  decoration: const InputDecoration(
                    labelText: 'Ruta de la carpeta',
                  ),
                  onSubmitted: (_) => _inspect(),
                  onChanged: (_) => setState(() {
                    _result = null;
                    _error = null;
                  }),
                ),
              ),
              IconAction(
                label: 'Buscar carpeta',
                icon: Icons.folder_open_outlined,
                onPressed: _busy || _picking ? null : _pickDirectory,
              ),
            ],
          ),
          if (_busy)
            const StateCard.loading(title: 'Inspeccionando…', compact: true),
          if (_error case final error?) Notice(title: error),
          if (_result case final result?)
            Notice(
              title: result.remote != null
                  ? 'Remoto de GitHub detectado: ${result.remote!.fullName}. Se vinculará ese remoto, sin publicar nada.'
                  : 'Sin remoto de GitHub. En el siguiente paso podrás publicarla o rechazarlo.',
              tone: result.remote == null
                  ? StatusTone.neutral
                  : StatusTone.success,
            ),
        ],
      ),
    ),
    actions: [
      IconAction(
        label: 'Cancelar',
        icon: Icons.close,
        onPressed: () => Navigator.pop(context),
      ),
      IconAction(
        label: _busy
            ? 'Inspeccionando…'
            : _result?.remote != null
            ? 'Vincular'
            : 'Continuar',
        icon: _result?.remote != null ? Icons.link : Icons.arrow_forward,
        filled: true,
        onPressed: _busy || _picking
            ? null
            : () {
                final result = _result;
                if (result == null) {
                  _inspect();
                } else {
                  Navigator.pop(context, (
                    path: _path.text.trim(),
                    repository: result,
                  ));
                }
              },
      ),
    ],
  );
}
