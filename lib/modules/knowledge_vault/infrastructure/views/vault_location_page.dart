import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/searchable_repository_list.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../application/vault_controller.dart';
import '../../application/vault_scan_controller.dart';
import '../../application/vault_scan_gateway.dart';
import '../../application/vault_template_gateway.dart';
import '../../domain/vault_location.dart';
import 'vault_same_repo_page.dart';
import 'vault_template_page.dart';
import 'vault_scan_page.dart';

/// Submódulo ya declarado en el repositorio de especificaciones.
typedef VaultSubmodule = ({String name, String path, String? url});

class VaultLocationPage extends StatefulWidget {
  const VaultLocationPage({
    super.key,
    required this.controller,
    required this.onClose,
    this.scanGateway,
    this.templateGateway,
    this.onRules,
    this.repositoryPath,
    this.submodules = const [],
    this.onCreateRepository,
    this.loadRepositories,
  });

  /// Repositorios sobre los que el usuario puede elegir (con búsqueda).
  final Future<List<VaultSubmodule>> Function()? loadRepositories;
  final Future<VaultSubmodule?> Function()? onCreateRepository;
  final List<VaultSubmodule> submodules;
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
  bool _showSubmodules = false;

  bool get _picking =>
      _showSubmodules || (_showRepository && widget.loadRepositories != null);
  VaultSubmodule? _submodule;

  @override
  void dispose() {
    _url.dispose();
    _path.dispose();
    super.dispose();
  }

  Future<void> _createRepository() async {
    final create = widget.onCreateRepository;
    if (create == null) return;
    final created = await create();
    if (!mounted || created == null || created.url == null) return;
    final templates = widget.templateGateway;
    if (templates == null) return;
    final linked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => VaultTemplatePage(
          gateway: templates,
          projectId: widget.controller.projectId,
          path: created.path,
          repositoryUrl: created.url,
          onCreated: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (!mounted || linked != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Base de conocimiento vinculada.')),
    );
    (widget.onRules ?? widget.onClose)();
  }

  Future<void> _recognize({bool validate = true}) async {
    if (_picking) {
      final submodule = _submodule;
      if (submodule?.url == null) return;
      _url.text = submodule!.url!;
      _path.text = submodule.path;
    } else if (validate && !_form.currentState!.validate()) {
      return;
    }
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
    final colors = context.palette;
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final busy = widget.controller.busy;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: 'Base de conocimiento',
                subtitle: '¿Dónde vive el Vault?',
                leading: [
                  IconAction(
                    label: 'Cancelar',
                    icon: Icons.close,
                    onPressed: busy ? null : widget.onClose,
                  ),
                ],
                actions: [
                  if (widget.onRules != null)
                    IconAction(
                      label: 'Reglas del Vault',
                      icon: Icons.rule,
                      onPressed: busy ? null : widget.onRules,
                    ),
                  IconAction(
                    label: 'Omitir',
                    icon: Icons.skip_next,
                    onPressed: busy ? null : widget.onClose,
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
                            'Base de conocimiento · opcional',
                            style: ChatTypography.section.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          Text(
                            'Un proyecto de Obsidian con las notas del proyecto. '
                            'Puedes omitirlo ahora y agregarlo cuando quieras.',
                            style: BrandTypography.body.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          _LocationOption(
                            title: 'Usar un repositorio existente',
                            description:
                                'Se agrega como submódulo del repositorio de especificaciones.',
                            icon: Icons.account_tree_outlined,
                            tag: 'Submódulo',
                            selected: _showRepository,
                            onTap: busy
                                ? null
                                : () => setState(() {
                                    _showRepository = true;
                                    _showSubmodules = false;
                                    _submodule = null;
                                  }),
                          ),
                          _LocationOption(
                            title: 'Usar un submódulo existente',
                            description: _usableSubmodules.isEmpty
                                ? 'El repositorio de especificaciones no declara submódulos.'
                                : 'Elige uno de los submódulos ya declarados.',
                            icon: Icons.subdirectory_arrow_right,
                            tag: 'Submódulo',
                            selected: _showSubmodules,
                            onTap: busy || _usableSubmodules.isEmpty
                                ? null
                                : () => setState(() {
                                    _showSubmodules = true;
                                    _showRepository = false;
                                    _submodule = null;
                                  }),
                          ),
                          _LocationOption(
                            title: 'Crear un repositorio nuevo',
                            description:
                                'Se crea en GitHub y se agrega como submódulo.',
                            icon: Icons.create_new_folder_outlined,
                            tag: 'Submódulo',
                            onTap:
                                busy ||
                                    widget.onCreateRepository == null ||
                                    widget.scanGateway == null
                                ? null
                                : _createRepository,
                          ),
                          _LocationOption(
                            title: 'Usar el repositorio de especificaciones',
                            description:
                                'El Vault vive en una carpeta del repositorio.',
                            icon: Icons.folder_outlined,
                            tag: 'Sin submódulo',
                            onTap: busy ? null : _chooseSameRepository,
                          ),
                          if (_showSubmodules)
                            SurfaceCard(
                              padding: EdgeInsets.zero,
                              child: Column(
                                children: [
                                  for (final module in _usableSubmodules)
                                    ListTile(
                                      selected: _submodule == module,
                                      onTap: busy
                                          ? null
                                          : () => setState(
                                              () => _submodule = module,
                                            ),
                                      leading: Icon(
                                        _submodule == module
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                      ),
                                      title: Text(module.name),
                                      subtitle: Text(module.path),
                                    ),
                                ],
                              ),
                            ),
                          if (_showRepository &&
                              widget.loadRepositories != null)
                            SearchableRepositoryList<VaultSubmodule>(
                              load: widget.loadRepositories!,
                              labelOf: _repositoryLabel,
                              wrapResults: (child) => SurfaceCard(
                                padding: EdgeInsets.zero,
                                child: child,
                              ),
                              itemBuilder: (_, entry) => ListTile(
                                selected: _submodule == entry,
                                onTap: !busy
                                    ? () => setState(() => _submodule = entry)
                                    : null,
                                leading: Icon(
                                  _submodule == entry
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                ),
                                title: Text(_repositoryLabel(entry)),
                              ),
                            ),
                          if (_showRepository &&
                              widget.loadRepositories == null)
                            SurfaceCard(
                              child: Form(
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
                            ),
                          if (widget.controller.error case final error?)
                            Notice(title: error, tone: StatusTone.error),
                          const Notice(
                            title:
                                'El puntero del Vault se versiona junto con las especificaciones.',
                            tone: StatusTone.neutral,
                            compact: true,
                          ),
                          const Divider(height: 1),
                          Row(
                            children: [
                              const Spacer(),
                              IconAction(
                                label: _showRepository || _showSubmodules
                                    ? 'Reconocer estructura'
                                    : 'Continuar',
                                icon: _showRepository || _showSubmodules
                                    ? Icons.check
                                    : Icons.arrow_forward,
                                compact: true,
                                filled: true,
                                onPressed:
                                    busy ||
                                        ((_showRepository || _showSubmodules) &&
                                            widget.scanGateway == null) ||
                                        (_picking && _submodule == null)
                                    ? null
                                    : _showRepository || _showSubmodules
                                    ? _recognize
                                    : () => setState(
                                        () => _showRepository = true,
                                      ),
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
          );
        },
      ),
    );
  }

  List<VaultSubmodule> get _usableSubmodules => [
    for (final module in widget.submodules)
      if (module.url != null) module,
  ];

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Completa este campo.' : null;
}

String _repositoryLabel(VaultSubmodule entry) {
  if (entry.name.contains('/')) return entry.name;
  final url = entry.url;
  if (url != null) {
    final uri = Uri.tryParse(url);
    final segments = uri?.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (segments != null && segments.length >= 2) {
      final repo = segments.last.endsWith('.git')
          ? segments.last.substring(0, segments.last.length - 4)
          : segments.last;
      final owner = segments[segments.length - 2];
      if (owner.isNotEmpty && repo.isNotEmpty) return '$owner/$repo';
    }
  }
  return entry.name;
}

class _LocationOption extends StatelessWidget {
  const _LocationOption({
    required this.title,
    required this.description,
    required this.icon,
    required this.tag,
    this.selected = false,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final String tag;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: EdgeInsets.zero,
    highlighted: selected,
    child: ListTile(
      selected: selected,
      enabled: onTap != null,
      onTap: onTap,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      trailing: StatusChip(label: tag),
    ),
  );
}
