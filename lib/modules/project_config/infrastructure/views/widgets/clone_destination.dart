import 'dart:async';
import 'dart:io' show Platform;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/services/project_config_controller.dart';
import '../../../domain/entities/project_configuration.dart';
import '../../../domain/repositories/project_config_repository.dart';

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
      if (mounted) setState(() => _error = 'No se pudo abrir el selector de carpetas.');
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
        widget.specs, parent, folder,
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
          _error = 'La carpeta cambió. Confirma el destino de nuevo.';
        });
        return;
      }
      final clone = widget.controller.cloneSpecs(
        widget.specs, parent, folder, submodules: _submodules,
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
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo preparar el repositorio.');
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
    final parent = _parent;
    final separator = Platform.pathSeparator;
    final path = parent == null
        ? null
        : '$parent${parent.endsWith(separator) ? '' : separator}${_folder.text}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(_parent ?? 'Elige la carpeta contenedora'),
        OutlinedButton(
          onPressed: _checking ? null : _pick,
          child: const Text('Buscar carpeta'),
        ),
        TextField(
          controller: _folder,
          enabled: !_checking,
          decoration: const InputDecoration(labelText: 'Nombre de carpeta'),
          onChanged: (_) => setState(() {
            _existing = null;
            _error = null;
          }),
        ),
        if (path != null) Text('Ruta final: $path'),
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            title: const Text('Clonar submódulos'),
            value: _submodules,
            onChanged: _checking
                ? null
                : (value) {
                    setState(() => _submodules = value!);
                  },
          ),
        ),
        if (_existing != null)
          const Text('Esta carpeta ya contiene un clon del mismo repositorio.'),
        if (_error case final error?)
          Semantics(liveRegion: true, child: Text(error)),
        if (_submoduleFailure case final failure?)
          Semantics(liveRegion: true, child: Text(failure)),
        if (_checking && _submoduleFailure == null)
          LinearProgressIndicator(
            value: _progress == 0 ? null : _progress / 100,
            semanticsLabel: cloning ? 'Clonando repositorio' : 'Verificando destino',
          ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 10,
          children: [
            OutlinedButton(
              onPressed: _checking ? null : widget.onCancel,
              child: const Text('Cancelar'),
            ),
            if (!cloning)
              OutlinedButton(
                onPressed: _checking ? null : widget.onBack,
                child: const Text('Atrás'),
              ),
            if (cloning)
              if (_submoduleFailure != null)
                FilledButton(
                  onPressed: _cancelling ? null : () {
                    _clone!.skipSubmodule();
                    setState(() => _submoduleFailure = null);
                  },
                  child: const Text('Continuar sin el submódulo'),
                ),
            if (cloning)
              OutlinedButton(
                onPressed: _cancelling ? null : () {
                  setState(() => _cancelling = true);
                  _clone!.cancel();
                },
                child: Text(_cancelling ? 'Cancelando…' : 'Cancelar clonado'),
              )
            else
              FilledButton(
                onPressed: _checking || _parent == null || _folder.text.isEmpty
                    ? null : _continue,
                child: Text(_existing == null ? 'Clonar repositorio' : 'Usar esta carpeta'),
              ),
          ],
        ),
      ],
    );
  }
}
