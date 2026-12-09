import '../../../../../shared/errors/user_message.dart';

import 'dart:async';
import 'dart:io' show Platform;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../application/services/project_config_controller.dart';
import '../../../domain/entities/project_configuration.dart';
import '../../../domain/repositories/project_config_repository.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/status_chip.dart';

class CloneDestination extends StatefulWidget {
  const CloneDestination({
    super.key,
    required this.controller,
    required this.specs,
    required this.onReady,
    required this.onCancel,
    required this.onBack,
  });

  final ProjectConfigController controller;
  final RepositoryAddress specs;
  final ValueChanged<String> onReady;
  final VoidCallback onCancel;
  final VoidCallback onBack;

  @override
  State<CloneDestination> createState() => _CloneDestinationState();
}

class _CloneDestinationState extends State<CloneDestination> {
  static const _destinationChanged =
      'La carpeta cambió. Confirma el destino de nuevo.';

  late final _folder = TextEditingController(text: widget.specs.name);
  String? _parent;
  String? _existing;
  String? _error;
  String? _submoduleFailure;
  bool _submodules = true;
  bool _checking = false;
  bool _cancelling = false;
  RepositoryClone? _clone;
  Timer? _progressTimer;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _restoreParent();
  }

  Future<void> _restoreParent() async {
    try {
      final parent = await widget.controller.lastCloneParent();
      if (mounted && _parent == null) setState(() => _parent = parent);
    } catch (_) {
      // The folder picker remains available if preferences cannot be read.
    }
  }

  Future<void> _pick() async {
    String? parent;
    try {
      parent = await FilePicker.platform.getDirectoryPath(
        initialDirectory: _parent,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo abrir el selector de carpetas.');
      }
      return;
    }
    if (!mounted || parent == null) return;
    setState(() {
      _parent = parent;
      _existing = null;
      _error = null;
    });
  }

  Future<void> _continue() async {
    final parent = _parent!;
    final folder = _folder.text;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final existing = await widget.controller.inspectCloneDestination(
        widget.specs,
        parent,
        folder,
      );
      if (!mounted) return;
      if (existing != null) {
        if (existing != _existing) {
          setState(() => _existing = existing);
          return;
        }
        if (!_submodules) {
          widget.onReady(existing);
          return;
        }
      } else if (_existing != null) {
        setState(() {
          _existing = null;
          _error = _destinationChanged;
        });
        return;
      }
      final clone = widget.controller.cloneSpecs(
        widget.specs,
        parent,
        folder,
        submodules: _submodules,
        reuseExisting: existing != null,
      );
      setState(() => _clone = clone);
      _progressTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
        final progress = clone.progress();
        final failure = clone.submoduleFailure();
        if (progress != _progress || failure != _submoduleFailure) {
          setState(() {
            _progress = progress;
            _submoduleFailure = failure;
          });
        }
      });
      final path = await clone.result;
      if (mounted) widget.onReady(path);
    } on ProjectConfigFailure catch (error) {
      if (mounted) setState(() => _error = userMessage(error));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo preparar el repositorio.');
      }
    } finally {
      _progressTimer?.cancel();
      if (mounted) {
        setState(() {
          _checking = false;
          _clone = null;
          _cancelling = false;
          _progress = 0;
          _submoduleFailure = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _clone?.cancel();
    _folder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cloning = _clone != null;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final parent = _parent;
    final separator = Platform.pathSeparator;
    final path = parent == null
        ? null
        : '$parent${parent.endsWith(separator) ? '' : separator}${_folder.text}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    Icon(Icons.folder_outlined, size: 18, color: muted),
                    Expanded(
                      child: Text(
                        _parent ?? 'Elige la carpeta contenedora',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _parent == null ? muted : null),
                      ),
                    ),
                    IconAction(
                      label: 'Buscar carpeta',
                      icon: Icons.folder_open_outlined,
                      onPressed: _checking ? null : _pick,
                    ),
                  ],
                ),
                TextField(
                  controller: _folder,
                  enabled: !_checking,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de carpeta',
                    prefixIcon: Icon(
                      Icons.create_new_folder_outlined,
                      size: 18,
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    _existing = null;
                    _error = null;
                  }),
                ),
                if (path != null)
                  Row(
                    spacing: 8,
                    children: [
                      Icon(
                        Icons.subdirectory_arrow_right,
                        size: 16,
                        color: muted,
                      ),
                      Expanded(
                        child: Text(
                          path,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ),
                    ],
                  ),
                const Divider(height: 1),
                Row(
                  spacing: 10,
                  children: [
                    Icon(Icons.account_tree_outlined, size: 18, color: muted),
                    const Expanded(child: Text('Clonar submódulos')),
                    Switch(
                      value: _submodules,
                      onChanged: _checking
                          ? null
                          : (value) => setState(() => _submodules = value),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_existing != null)
          const Notice(
            title: 'Esta carpeta ya contiene un clon del mismo repositorio.',
            tone: StatusTone.success,
          ),
        if (_error case final error?)
          Notice(
            title: error,
            tone: error == _destinationChanged
                ? StatusTone.warning
                : StatusTone.error,
          ),
        if (_submoduleFailure case final failure?) Notice(title: failure),
        if (_checking && _submoduleFailure == null)
          StateCard.loading(
            progress: _cancelling || _progress == 0 ? null : _progress / 100,
            title: _cancelling
                ? 'Cancelando…'
                : cloning
                ? 'Clonando repositorio'
                : 'Verificando destino',
          ),
        Row(
          spacing: 10,
          children: [
            IconAction(
              label: 'Cancelar',
              icon: Icons.close,
              onPressed: _checking ? null : widget.onCancel,
            ),
            if (!cloning)
              IconAction(
                label: 'Atrás',
                icon: Icons.arrow_back,
                onPressed: _checking ? null : widget.onBack,
              ),
            const Spacer(),
            if (cloning)
              if (_submoduleFailure != null)
                IconAction(
                  label: 'Continuar sin el submódulo',
                  icon: Icons.skip_next,
                  filled: true,
                  onPressed: _cancelling
                      ? null
                      : () {
                          _clone!.skipSubmodule();
                          setState(() => _submoduleFailure = null);
                        },
                ),
            if (cloning)
              IconAction(
                label: _cancelling ? 'Cancelando…' : 'Cancelar clonado',
                icon: Icons.stop_circle_outlined,
                onPressed: _cancelling
                    ? null
                    : () {
                        setState(() => _cancelling = true);
                        _clone!.cancel();
                      },
              )
            else
              IconAction(
                label: _existing == null
                    ? 'Clonar repositorio'
                    : 'Usar esta carpeta',
                icon: _existing == null
                    ? Icons.cloud_download_outlined
                    : Icons.check,
                filled: true,
                onPressed: _checking || _parent == null || _folder.text.isEmpty
                    ? null
                    : _continue,
              ),
          ],
        ),
      ],
    );
  }
}
