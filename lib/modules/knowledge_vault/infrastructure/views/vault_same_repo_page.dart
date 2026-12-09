import '../../../../shared/errors/user_message.dart';

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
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
      if (mounted) {
        _pickError = 'No se pudo abrir el selector: ${userMessage(error)}';
      }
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
    final colors = context.palette;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final busy = widget.controller.busy;
        return PopScope(
          canPop: !busy,
          child: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  title: 'Mismo repositorio de especificaciones',
                  subtitle: '¿En qué carpeta va el Vault?',
                  leading: [
                    IconAction(
                      label: 'Atrás',
                      icon: Icons.arrow_back,
                      onPressed: busy
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                if (busy)
                  const LinearProgressIndicator(
                    minHeight: WorkspaceLayout.progressHeight,
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: WorkspaceLayout.pagePadding,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: WorkspaceLayout.maxWidth,
                        ),
                        child: Column(
                          spacing: WorkspaceLayout.sectionGap,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Las notas se versionan junto con las especificaciones, sin submódulo.',
                              style: BrandTypography.body.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final options = _options(busy);
                                final preview = _preview(context);
                                if (constraints.maxWidth < 680) {
                                  return Column(
                                    spacing: 18,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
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
                            if (widget.controller.error case final error?)
                              Notice(title: error, tone: StatusTone.error),
                            const Divider(height: 1),
                            Row(
                              spacing: WorkspaceLayout.controlGap,
                              children: [
                                const Spacer(),
                                if (widget.templateGateway case final gateway?)
                                  OutlinedButton(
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
              ],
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
            (
              _Folder.recommended,
              _defaultPath,
              'Junto a la configuración de Umbrella.',
            ),
            (_Folder.root, './', 'La raíz del repositorio es el Vault.'),
            (
              _Folder.custom,
              'Otra ruta…',
              'Elige una carpeta del repositorio.',
            ),
          ])
            SurfaceCard(
              padding: EdgeInsets.zero,
              highlighted: _folder == value,
              child: RadioListTile<_Folder>(
                value: value,
                enabled: !busy,
                selected: _folder == value,
                title: Text(title),
                subtitle: Text(description),
                secondary: value == _Folder.recommended
                    ? const StatusChip(
                        label: 'Recomendada',
                        tone: StatusTone.success,
                      )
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
                    : IconAction(
                        label: 'Buscar carpeta',
                        icon: Icons.folder_open,
                        compact: true,
                        borderless: true,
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
          Notice(
            title: _path == '.'
                ? 'La alimentación excluye solo los archivos del Vault y sus reglas.'
                : 'La alimentación excluye esta carpeta para evitar releer las notas.',
            tone: StatusTone.neutral,
            compact: true,
          ),
        ],
      ),
    ),
  );

  Widget _preview(BuildContext context) {
    final parts = _path
        .split(RegExp(r'[/\\]+'))
        .where((part) => part.isNotEmpty && part != '.')
        .toList();
    final atRoot = _path == '.';
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Así quedará el repositorio',
          style: ChatTypography.section.copyWith(color: context.palette.muted),
        ),
        SurfaceCard(
          child: Column(
            spacing: 8,
            children: [
              _entry(
                context,
                'Repositorio de especificaciones',
                0,
                vault: atRoot,
              ),
              _entry(context, 'specs/', 1),
              for (final (index, part) in parts.indexed)
                _entry(
                  context,
                  '$part/',
                  index + 1,
                  vault: index == parts.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _entry(
    BuildContext context,
    String name,
    int level, {
    bool vault = false,
  }) => Padding(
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
