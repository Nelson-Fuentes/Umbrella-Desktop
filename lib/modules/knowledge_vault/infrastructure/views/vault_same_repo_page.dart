import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../application/vault_controller.dart';
import '../../application/vault_template_gateway.dart';
import 'vault_template_page.dart';

enum _Folder { recommended, root, custom }

class VaultSameRepoPage extends StatefulWidget {
  const VaultSameRepoPage({
    super.key,
    required this.controller,
    required this.onLinked,
    this.templateGateway,
    this.repositoryPath,
    this.pickDirectory,
  });

  final VaultController controller;
  final VoidCallback onLinked;
  final VaultTemplateGateway? templateGateway;
  final String? repositoryPath;
  final Future<String?> Function(String initialDirectory)? pickDirectory;

  @override
  State<VaultSameRepoPage> createState() => _VaultSameRepoPageState();
}

class _VaultSameRepoPageState extends State<VaultSameRepoPage> {
  static const _defaultPath = '.umbrella/.vault';
  final _form = GlobalKey<FormState>();
  final _customPath = TextEditingController();
  _Folder _folder = _Folder.recommended;
  bool _picking = false;
  String? _pickError;

  Future<void> _browse(String root) async {
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final pick =
          widget.pickDirectory ??
          (String initial) => FilePicker.platform.getDirectoryPath(
            dialogTitle: 'Elige la carpeta del Vault',
            // Zenity abre la carpeta superior si falta la barra final.
            initialDirectory: Platform.isLinux
                ? '$initial${p.separator}'
                : initial,
          );
      final picked = await pick(root);
      if (!mounted || picked == null) return;
      if (p.equals(root, picked)) {
        _folder = _Folder.root;
      } else if (p.isWithin(root, picked)) {
        _customPath.text = p.posix.joinAll(
          p.split(p.relative(picked, from: root)),
        );
      } else {
        _pickError = 'Elige una carpeta dentro del repositorio.';
      }
    } catch (error) {
      if (mounted) _pickError = 'No se pudo abrir el selector: $error';
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String get _path => switch (_folder) {
    _Folder.recommended => _defaultPath,
    _Folder.root => '.',
    _Folder.custom => _customPath.text.trim(),
  };

  @override
  void dispose() {
    _customPath.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    if (!_form.currentState!.validate()) return;
    final linked = await widget.controller.linkSameRepository(_path);
    if (!mounted || !linked) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Base de conocimiento vinculada.')),
    );
    widget.onLinked();
  }

  Future<void> _create(VaultTemplateGateway gateway) async {
    if (!_form.currentState!.validate()) return;
    final linked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => VaultTemplatePage(
          gateway: gateway,
          projectId: widget.controller.projectId,
          path: _path,
          onCreated: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (mounted && linked == true) widget.onLinked();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final busy = widget.controller.busy;
        return PopScope(
          canPop: !busy,
          child: Scaffold(
            backgroundColor: context.brand.surface,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              toolbarHeight: 44,
              title: const Text('Umbrella'),
              actions: const [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Center(child: Text('Base de conocimiento')),
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    spacing: 16,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Mismo repositorio de especificaciones',
                        style: theme.textTheme.labelLarge,
                      ),
                      Text(
                        '¿En qué carpeta va el Vault?',
                        style: theme.textTheme.headlineLarge,
                      ),
                      const Text(
                        'Las notas se versionan junto con las especificaciones, sin submódulo.',
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final options = _options(busy);
                          final preview = _preview(context);
                          if (constraints.maxWidth < 680) {
                            return Column(
                              spacing: 18,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [options, preview],
                            );
                          }
                          return Row(
                            spacing: 18,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: options),
                              Expanded(flex: 5, child: preview),
                            ],
                          );
                        },
                      ),
                      if (busy) const LinearProgressIndicator(),
                      if (widget.controller.error case final error?)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: TextStyle(color: context.brand.error),
                          ),
                        ),
                      const Divider(height: 1),
                      Row(
                        children: [
                          IconAction(
                            label: 'Atrás',
                            icon: Icons.arrow_back,
                            compact: true,
                            onPressed: busy
                                ? null
                                : () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          if (widget.templateGateway case final gateway?)
                            TextButton(
                              onPressed: busy || _folder == _Folder.root
                                  ? null
                                  : () => _create(gateway),
                              child: const Text('Crear un Vault nuevo'),
                            ),
                          IconAction(
                            label: 'Continuar',
                            icon: Icons.arrow_forward,
                            compact: true,
                            filled: true,
                            onPressed: busy ? null : _link,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _options(bool busy) => Form(
    key: _form,
    child: RadioGroup<_Folder>(
      groupValue: _folder,
      onChanged: (value) {
        if (!busy && value != null) setState(() => _folder = value);
      },
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (value, title, description) in const [
            (_Folder.recommended, _defaultPath, 'Junto a la configuración de Umbrella.'),
            (_Folder.root, './', 'La raíz del repositorio es el Vault.'),
            (_Folder.custom, 'Otra ruta…', 'Elige una carpeta del repositorio.'),
          ])
            Card(
              margin: EdgeInsets.zero,
              child: RadioListTile<_Folder>(
                value: value,
                enabled: !busy,
                selected: _folder == value,
                title: Text(title),
                subtitle: Text(description),
                secondary: value == _Folder.recommended
                    ? const Text('Recomendada')
                    : null,
              ),
            ),
          if (_folder == _Folder.custom)
            TextFormField(
              controller: _customPath,
              enabled: !busy,
              decoration: InputDecoration(
                labelText: 'Ruta dentro del repositorio',
                hintText: 'docs/conocimiento',
                errorText: _pickError,
                suffixIcon: widget.repositoryPath == null
                    ? null
                    : IconButton(
                        tooltip: 'Buscar carpeta',
                        icon: const Icon(Icons.folder_open),
                        onPressed: busy || _picking
                            ? null
                            : () => _browse(widget.repositoryPath!),
                      ),
              ),
              onChanged: (_) => setState(() {}),
              validator: (value) {
                final path = value?.trim() ?? '';
                if (path.isEmpty) return 'Indica una carpeta.';
                final normalized = p.normalize(path);
                return p.isAbsolute(normalized) ||
                        p.split(normalized).first == '..'
                    ? 'Elige una carpeta dentro del repositorio.'
                    : null;
              },
            ),
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(
              _path == '.'
                  ? 'La alimentación excluye solo los archivos del Vault y sus reglas.'
                  : 'La alimentación excluye esta carpeta para evitar releer las notas.',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _preview(BuildContext context) {
    final parts = _path.split(RegExp(r'[/\\]+')).where(
      (part) => part.isNotEmpty && part != '.',
    ).toList();
    final atRoot = _path == '.';
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Así quedará el repositorio',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 8,
              children: [
                _entry(context, 'Repositorio de especificaciones', 0, vault: atRoot),
                _entry(context, 'specs/', 1),
                for (final (index, part) in parts.indexed)
                  _entry(context, '$part/', index + 1, vault: index == parts.length - 1),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _entry(BuildContext context, String name, int level, {bool vault = false}) =>
      Padding(
        padding: EdgeInsetsDirectional.only(start: 16.0 * level.clamp(0, 5)),
        child: Row(
          spacing: 8,
          children: [
            Icon(
              Icons.folder_outlined,
              size: 18,
              color: vault ? context.brand.primary : null,
            ),
            Expanded(child: Text(vault ? '$name · Vault' : name)),
          ],
        ),
      );
}
