import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../application/vault_controller.dart';
import '../../application/vault_scan_controller.dart';
import '../../application/vault_scan_gateway.dart';
import '../../application/vault_template_gateway.dart';
import '../../domain/vault_location.dart';
import 'vault_same_repo_page.dart';
import 'vault_scan_page.dart';

class VaultLocationPage extends StatefulWidget {
  const VaultLocationPage({
    super.key,
    required this.controller,
    required this.onClose,
    this.scanGateway,
    this.templateGateway,
    this.onRules,
    this.repositoryPath,
  });

  final VaultController controller;
  final VoidCallback onClose;
  final VaultScanGateway? scanGateway;
  final VaultTemplateGateway? templateGateway;
  final VoidCallback? onRules;
  final String? repositoryPath;

  @override
  State<VaultLocationPage> createState() => _VaultLocationPageState();
}

class _VaultLocationPageState extends State<VaultLocationPage> {
  final _url = TextEditingController();
  final _path = TextEditingController(text: 'Umbrella-Vault');
  final _form = GlobalKey<FormState>();
  bool _showRepository = false;

  @override
  void dispose() {
    _url.dispose();
    _path.dispose();
    super.dispose();
  }

  Future<void> _recognize() async {
    if (!_form.currentState!.validate()) return;
    final gateway = widget.scanGateway;
    if (gateway == null) return;
    final location = VaultLocation(
      repositoryUrl: _url.text.trim(),
      path: _path.text.trim(),
    );
    final scan = VaultScanController(
      gateway,
      widget.controller.projectId,
      location,
    );
    final linked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => VaultScanPage(controller: scan)),
    );
    if (!mounted || linked != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Base de conocimiento vinculada.')),
    );
    (widget.onRules ?? widget.onClose)();
  }

  Future<void> _chooseSameRepository() async {
    widget.controller.clearError();
    final linked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => VaultSameRepoPage(
          controller: widget.controller,
          templateGateway: widget.templateGateway,
          repositoryPath: widget.repositoryPath,
          onLinked: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (!mounted) return;
    widget.controller.clearError();
    if (linked == true) (widget.onRules ?? widget.onClose)();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.brand;
    return Scaffold(
      backgroundColor: colors.surface,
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
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final busy = widget.controller.busy;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Base de conocimiento · opcional',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '¿Dónde vive el Vault?',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const Text(
                      'Un proyecto de Obsidian con las notas del proyecto. '
                      'Puedes omitirlo ahora y agregarlo cuando quieras.',
                    ),
                    _LocationOption(
                      title: 'Usar un repositorio existente',
                      description:
                          'Se agrega como submódulo del repositorio de especificaciones.',
                      icon: Icons.account_tree_outlined,
                      tag: 'Submódulo',
                      selected: true,
                      onTap: busy
                          ? null
                          : () => setState(() => _showRepository = true),
                    ),
                    const _LocationOption(
                      title: 'Crear un repositorio nuevo',
                      description: 'Podrás partir de la plantilla de Karpathy.',
                      icon: Icons.create_new_folder_outlined,
                      tag: 'Submódulo',
                    ),
                    _LocationOption(
                      title: 'Usar el repositorio de especificaciones',
                      description:
                          'El Vault vive en una carpeta del repositorio.',
                      icon: Icons.folder_outlined,
                      tag: 'Sin submódulo',
                      foreground: Theme.of(context).disabledColor,
                      onTap: busy ? null : _chooseSameRepository,
                    ),
                    if (_showRepository)
                      Form(
                        key: _form,
                        child: Column(
                          spacing: 12,
                          children: [
                            TextFormField(
                              controller: _url,
                              enabled: !busy,
                              decoration: const InputDecoration(
                                labelText: 'URL del repositorio',
                                hintText:
                                    'https://github.com/organización/vault.git',
                              ),
                              validator: _required,
                            ),
                            TextFormField(
                              controller: _path,
                              enabled: !busy,
                              decoration: const InputDecoration(
                                labelText: 'Carpeta del submódulo',
                              ),
                              validator: _required,
                            ),
                          ],
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                    if (widget.controller.error case final error?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    const ListTile(
                      leading: Icon(Icons.link),
                      title: Text(
                        'El puntero del Vault se versiona junto con las especificaciones.',
                      ),
                    ),
                    const Divider(height: 1),
                    Row(
                      children: [
                        IconAction(
                          label: 'Cancelar',
                          icon: Icons.close,
                          compact: true,
                          onPressed: busy ? null : widget.onClose,
                        ),
                        const Spacer(),
                        if (widget.onRules != null)
                          TextButton(
                            onPressed: busy ? null : widget.onRules,
                            child: const Text('Reglas del Vault'),
                          ),
                        TextButton(
                          onPressed: busy ? null : widget.onClose,
                          child: const Text('Omitir'),
                        ),
                        IconAction(
                          label: _showRepository
                              ? 'Reconocer estructura'
                              : 'Continuar',
                          icon: _showRepository
                              ? Icons.check
                              : Icons.arrow_forward,
                          compact: true,
                          filled: true,
                          onPressed:
                              busy ||
                                  (_showRepository &&
                                      widget.scanGateway == null)
                              ? null
                              : _showRepository
                              ? _recognize
                              : () => setState(() => _showRepository = true),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Completa este campo.' : null;
}

class _LocationOption extends StatelessWidget {
  const _LocationOption({
    required this.title,
    required this.description,
    required this.icon,
    required this.tag,
    this.selected = false,
    this.foreground,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final String tag;
  final bool selected;
  final Color? foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: selected ? context.brand.primary : context.brand.outline,
      ),
    ),
    child: ListTile(
      selected: selected,
      enabled: onTap != null,
      textColor: foreground,
      iconColor: foreground,
      onTap: onTap,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      trailing: Text(tag, style: Theme.of(context).textTheme.labelSmall),
    ),
  );
}
