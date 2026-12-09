import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../domain/enums/schema_compatibility_status.dart';
import '../../application/services/project_config_controller.dart';
import 'tabs/repositories_tab.dart';
import 'tabs/submodules_tab.dart';
import 'tabs/workflow_tab.dart';
import '../../domain/entities/project_configuration.dart';
import '../../application/usecases/save_workflow.dart';
import 'widgets/repository_link_card.dart';
import 'widgets/clone_destination.dart';
import 'widgets/schema_version_banner.dart';

class ProjectConfigScreen extends StatelessWidget {
  const ProjectConfigScreen({
    super.key,
    required this.controller,
    required this.owner,
    this.addingProject = false,
    this.githubProjectNodeId,
    required this.onProjectAdded,
    required this.onCancelSetup,
    this.onBack,
    this.onConfigureVault,
    this.onRemoveVault,
    this.onLinkVaultFolder,
    this.onProjectAddedForVault,
  });

  final ProjectConfigController controller;
  final String owner;
  final bool addingProject;
  final String? githubProjectNodeId;
  final VoidCallback onProjectAdded;
  final VoidCallback onCancelSetup;
  final VoidCallback? onBack;
  final VoidCallback? onConfigureVault;
  final VoidCallback? onRemoveVault;
  final Future<void> Function(String)? onLinkVaultFolder;
  final VoidCallback? onProjectAddedForVault;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final project = controller.activeProject;
        return ColoredBox(
          color: context.palette.background,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: 'Configuración del proyecto',
                subtitle: [
                  if (project != null) project.fullName,
                  'Se guarda en .umbrella/config.json y se comparte con quien clone el repositorio.',
                ].join(' · '),
                actions: [
                  if (onBack != null)
                    IconAction(
                      label: 'Volver',
                      icon: Icons.arrow_back,
                      onPressed: onBack,
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: WorkspaceLayout.pagePadding,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: WorkspaceLayout.maxWidth,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: addingProject
                            ? _ProjectSetup(
                                key: ValueKey(githubProjectNodeId),
                                controller: controller,
                                owner: owner,
                                githubProjectNodeId: githubProjectNodeId,
                                onFinish: onProjectAdded,
                                onFinishForVault: onProjectAddedForVault,
                                onCancel: onCancelSetup,
                              )
                            : _configuration(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _configuration() {
    final config = controller.configuration;
    final error = controller.error;
    final retry = IconAction(
      label: 'Volver a cargar',
      icon: Icons.refresh,
      onPressed: controller.load,
    );
    if (config == null) {
      return _TabContent(
        child: switch (error) {
          final String error => StateCard.error(title: error, actions: [retry]),
          _ when controller.busy => const StateCard.loading(
            title: 'Cargando configuración…',
          ),
          _ => _UnconfiguredProject(
            controller: controller,
            owner: owner,
            onConfigureVault: onConfigureVault,
          ),
        },
      );
    }

    final enabled = controller.canWrite;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TabBar(
          tabAlignment: TabAlignment.start,
          isScrollable: true,
          labelPadding: EdgeInsets.zero,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: [
            _IconTab('Repositorios', Icons.folder_outlined),
            _IconTab('Submódulos', Icons.account_tree_outlined),
            _IconTab('Workflow', Icons.view_kanban_outlined),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _configTab(
                config,
                RepositoriesTab(
                  controller: controller,
                  owner: owner,
                  onConfigureVault: onConfigureVault,
                  onRemoveVault: onRemoveVault,
                ),
                retry,
              ),
              _configTab(
                config,
                SubmodulesTab(
                  submodules: config.submodules,
                  specs: config.specsRepository,
                  vault: config.vault == null ? config.vaultRepository : null,
                  vaultLink: config.vault,
                  onLinkVaultFolder: enabled && config.vault == null
                      ? onLinkVaultFolder
                      : null,
                  onUseAsVault:
                      enabled &&
                          config.vault == null &&
                          onLinkVaultFolder == null
                      ? controller.useSubmoduleAsVault
                      : null,
                  onRescan: enabled ? controller.rescan : null,
                ),
                retry,
              ),
              _configTab(
                config,
                WorkflowTab(
                  key: ValueKey(controller.activeProjectId),
                  statuses: config.workflow,
                  enabled: enabled,
                  onRestore: controller.restoreWorkflow,
                  onChanged: controller.editWorkflow,
                ),
                retry,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.only(top: WorkspaceLayout.controlGap),
          child: Row(
            spacing: WorkspaceLayout.controlGap,
            children: [
              Expanded(
                child: Text(
                  controller.hasUnsavedChanges
                      ? 'Hay cambios sin guardar'
                      : 'Sin cambios por guardar',
                  style: BrandTypography.caption,
                ),
              ),
              IconAction(
                label: 'Descartar cambios',
                icon: Icons.undo,
                onPressed: enabled && controller.hasUnsavedChanges
                    ? controller.discardChanges
                    : null,
              ),
              IconAction(
                label: 'Guardar cambios',
                icon: Icons.save_outlined,
                filled: true,
                onPressed: controller.canSave
                    ? controller.saveConfiguration
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _configTab(
    ProjectConfiguration config,
    Widget content,
    Widget retry,
  ) => _TabContent(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WorkspaceLayout.sectionGap,
      children: [
        if (controller.compatibility != SchemaCompatibilityStatus.upToDate)
          SchemaVersionBanner(
            compatibility: controller.compatibility,
            schemaVersion: config.schemaVersion,
            currentSchemaVersion: controller.currentSchemaVersion,
          ),
        if (controller.busy)
          const StateCard.loading(
            title: 'Cargando configuración…',
            compact: true,
          ),
        if (controller.error case final error?)
          Notice(title: error, actions: [retry]),
        content,
      ],
    ),
  );
}

/// Pestaña solo con icono: tooltip y semántica con el nombre de la pestaña.
class _IconTab extends StatelessWidget implements PreferredSizeWidget {
  const _IconTab(this.label, this.icon);

  final String label;
  final IconData icon;

  @override
  Size get preferredSize => const Size.fromHeight(IconAction.extent);

  @override
  Widget build(BuildContext context) => Tab(
    height: IconAction.extent,
    child: Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: SizedBox(
          width: ProjectConfigLayout.tabWidth,
          child: Icon(icon, size: 18),
        ),
      ),
    ),
  );
}

class _TabContent extends StatelessWidget {
  const _TabContent({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: WorkspaceLayout.sectionGap),
    child: child,
  );
}

class _UnconfiguredProject extends StatelessWidget {
  const _UnconfiguredProject({
    required this.controller,
    required this.owner,
    this.onConfigureVault,
  });

  final ProjectConfigController controller;
  final String owner;
  final VoidCallback? onConfigureVault;

  @override
  Widget build(BuildContext context) {
    final project = controller.activeProject;
    return StateCard.empty(
      title: 'Este proyecto está sin configurar',
      message: project == null
          ? 'Vincula el repositorio de especificaciones para comenzar.'
          : '${project.fullName} no tiene la carpeta de configuración, o está incompleta.',
      actions: [
        Tooltip(
          message: 'Completar configuración',
          child: FilledButton.icon(
            label: const Text('Completar configuración'),
            icon: const Icon(Icons.tune),
            onPressed: controller.canWrite
                ? () => showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (dialogContext) => DialogFrame(
                      title: 'Completar configuración',
                      width: ProjectConfigLayout.setupWidth,
                      content: SizedBox(
                        height: ProjectConfigLayout.setupHeight,
                        child: _ProjectSetup(
                          controller: controller,
                          owner: owner,
                          existingSpecs: project == null
                              ? null
                              : RepositoryAddress(project.owner, project.name),
                          onFinish: () => Navigator.pop(dialogContext),
                          onFinishForVault: onConfigureVault == null
                              ? null
                              : () {
                                  Navigator.pop(dialogContext);
                                  onConfigureVault!();
                                },
                          onCancel: () => Navigator.pop(dialogContext),
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _ProjectSetup extends StatefulWidget {
  const _ProjectSetup({
    super.key,
    required this.controller,
    required this.owner,
    this.existingSpecs,
    this.githubProjectNodeId,
    required this.onFinish,
    this.onFinishForVault,
    required this.onCancel,
  });

  final ProjectConfigController controller;
  final String owner;
  final RepositoryAddress? existingSpecs;
  final String? githubProjectNodeId;
  final VoidCallback onFinish;
  final VoidCallback? onFinishForVault;
  final VoidCallback onCancel;

  @override
  State<_ProjectSetup> createState() => _ProjectSetupState();
}

class _ProjectSetupState extends State<_ProjectSetup> {
  int _step = 0;
  bool _editing = false;
  int _selectionToken = 0;
  bool _submodulesReady = false;
  bool _configureVaultAfterSetup = false;
  ProjectConfiguration? _draft;
  String? _localPath;
  String? _selectionError;
  ({RepositoryAddress repository, String? path})? _pendingSpecs;

  Future<void> _selectSpecs(RepositoryAddress repository, String? path) async {
    final selection = ++_selectionToken;
    final preview = await widget.controller.previewSetup(repository);
    if (!mounted || selection != _selectionToken) return;
    if (preview == null) {
      setState(() => _pendingSpecs = (repository: repository, path: path));
      return;
    }
    setState(() {
      _pendingSpecs = null;
      _draft = ProjectConfiguration(
        schemaVersion: preview.schemaVersion,
        specsRepository: repository is RepositoryRef
            ? repository
            : preview.specsRepository,
        vaultRepository: preview.vaultRepository,
        vault: preview.vault,
        submodules: preview.submodules,
        workflow: preview.workflow,
      );
      _localPath = path;
      _step = path == null ? 1 : 2;
    });
  }

  Future<void> _selectVault(RepositoryAddress repository, String? _) async {
    if (repository.matches(_draft!.specsRepository)) {
      setState(
        () => _selectionError =
            'Elige una base de conocimiento distinta del repositorio de especificaciones.',
      );
      return;
    }
    setState(() {
      _selectionError = null;
      _draft = _draft!.edit(
        vaultRepository: repository is RepositoryRef
            ? repository
            : RepositoryRef(repository.owner, repository.name, isPrivate: true),
      );
      _step = 3;
    });
    await _reviewSubmodules();
  }

  Future<void> _reviewSubmodules() async {
    setState(() {
      _selectionError = null;
      _step = 3;
    });
    final modules = await widget.controller.previewLocalSubmodules(_localPath!);
    if (!mounted || modules == null) return;
    setState(() {
      _submodulesReady = true;
      _draft = _draft!.edit(
        vaultRepository: _draft!.vaultRepository,
        submodules: modules,
      );
    });
  }

  int _visibleStep(int step) =>
      widget.onFinishForVault != null && step > 2 ? step - 1 : step;

  void _editWorkflow(List<WorkflowStatus> statuses) => setState(() {
    _draft = _draft!.edit(
      vaultRepository: _draft!.vaultRepository,
      workflow: statuses,
    );
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final step = _step;
      final (heading, help) = switch (step) {
        0 => (
          'Elige tu repositorio de especificaciones',
          'Aquí se guardará la configuración del proyecto. Necesitas permisos de administración.',
        ),
        1 => (
          'Elige la carpeta de destino',
          'Selecciona dónde guardar el repositorio de especificaciones.',
        ),
        2 => (
          'Vincula una base de conocimiento',
          'Opcional. Se acepta cualquier repositorio, sin revisar su contenido.',
        ),
        3 => (
          'Revisa los submódulos',
          'Estos son los submódulos declarados en el repositorio de especificaciones.',
        ),
        _ => (
          'Confirma el workflow',
          'Puedes aceptar los estados propuestos o definir los tuyos.',
        ),
      };
      final statuses = _draft?.workflow ?? const <WorkflowStatus>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            heading,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          Text(
            help,
            textAlign: TextAlign.center,
            style: BrandTypography.caption,
          ),
          Wrap(
            spacing: 20,
            alignment: WrapAlignment.center,
            children: [
              for (final (index, label)
                  in [
                    'Especificaciones',
                    'Destino',
                    if (widget.onFinishForVault == null)
                      'Base de conocimiento (opcional)',
                    'Submódulos',
                    'Workflow',
                  ].indexed.map(
                    (entry) => (entry.$1, '${entry.$1 + 1} · ${entry.$2}'),
                  ))
                Container(
                  padding: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: index == _visibleStep(step)
                            ? context.brand.primary
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(label),
                ),
            ],
          ),
          if (controller.busy && step != 1)
            const StateCard.loading(
              title: 'Preparando configuración…',
              compact: true,
            ),
          if ((_selectionError ?? controller.error) case final error?)
            Notice(title: error),
          if (_pendingSpecs
              case (repository: final repository, path: final path)?)
            Align(
              alignment: Alignment.centerLeft,
              child: IconAction(
                label: 'Reintentar lectura de ${repository.fullName}',
                icon: Icons.refresh,
                onPressed: controller.canWrite
                    ? () => _selectSpecs(repository, path)
                    : null,
              ),
            ),
          Expanded(
            child: _TabContent(
              child: switch (step) {
                0 when widget.existingSpecs != null => SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    title: Text(widget.existingSpecs!.fullName),
                    trailing: IconAction(
                      label: 'Usar este',
                      icon: Icons.check,
                      onPressed: controller.canWrite
                          ? () => _selectSpecs(widget.existingSpecs!, null)
                          : null,
                    ),
                  ),
                ),
                1 => CloneDestination(
                  controller: controller,
                  specs: _draft!.specsRepository,
                  onReady: (path) {
                    if (widget.onFinishForVault != null) {
                      // La base de conocimiento se configura al guardar, en su
                      // propio asistente: no hay un paso intermedio duplicado.
                      setState(() {
                        _localPath = path;
                        _configureVaultAfterSetup = true;
                      });
                      _reviewSubmodules();
                      return;
                    }
                    setState(() {
                      _localPath = path;
                      _step = 2;
                    });
                  },
                  onCancel: widget.onCancel,
                  onBack: () => setState(() {
                    _selectionToken++;
                    _draft = null;
                    _localPath = null;
                    _pendingSpecs = null;
                    _step = 0;
                  }),
                ),
                2 when _draft?.vault != null => RepositoryLinkCard(
                  title: 'Base de conocimiento',
                  vault: _draft!.vault,
                  repository: _draft!.vault!.submodule
                      ? _draft!.vaultRepository
                      : null,
                  actions: const [],
                ),
                0 || 2 => RepositoriesTab(
                  controller: controller,
                  owner: widget.owner,
                  addingProject: true,
                  setupRole: step == 0
                      ? RepositoryRole.specs
                      : RepositoryRole.vault,
                  onSetupSelection: step == 0 ? _selectSpecs : _selectVault,
                  setupSpecs: _draft?.specsRepository,
                  allowKnownSpecs: widget.githubProjectNodeId != null,
                ),
                3 when _submodulesReady => SubmodulesTab(
                  submodules: _draft!.submodules,
                  specs: _draft!.specsRepository,
                  vault: _draft!.vault == null ? _draft!.vaultRepository : null,
                  vaultLink: _draft!.vault,
                  onRescan: controller.busy ? null : _reviewSubmodules,
                ),
                3 => Column(
                  children: [
                    if (!controller.busy)
                      IconAction(
                        label: 'Reintentar reconocimiento',
                        icon: Icons.refresh,
                        onPressed: _reviewSubmodules,
                      ),
                  ],
                ),
                _ when _editing || statuses.isEmpty => WorkflowTab(
                  statuses: statuses,
                  enabled: controller.canWrite,
                  onRestore: controller.restoreWorkflow,
                  onChanged: _editWorkflow,
                ),
                _ => SurfaceCard(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Text(
                          widget.existingSpecs != null
                              ? 'Estados del workflow'
                              : 'Estados de partida',
                          style: BrandTypography.sectionTitle,
                        ),
                        Text(statuses.map((status) => status.name).join(' → ')),
                        IconAction(
                          label: 'Editar estados',
                          icon: Icons.edit_outlined,
                          onPressed: () => setState(() => _editing = true),
                        ),
                      ],
                    ),
                  ),
                ),
              },
            ),
          ),
          if (step > 1)
            Text(
              'Los vínculos y el workflow se aplicarán al guardar la configuración.',
              style: BrandTypography.caption,
            ),
          if (step != 1) Divider(height: 1, color: context.brand.outline),
          if (step != 1)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              children: [
                IconAction(
                  label: 'Cancelar',
                  icon: Icons.close,
                  onPressed: controller.busy ? null : widget.onCancel,
                ),
                if (step == 2)
                  if (_draft?.vault == null && _draft?.vaultRepository != null)
                    IconAction(
                      label: 'Omitir por ahora',
                      icon: Icons.skip_next,
                      onPressed: controller.busy
                          ? null
                          : () {
                              setState(() {
                                _draft = _draft!.edit(vaultRepository: null);
                              });
                              _reviewSubmodules();
                            },
                    ),
                if (step == 2)
                  IconAction(
                    label:
                        _draft?.vault == null && _draft?.vaultRepository == null
                        ? 'Omitir por ahora'
                        : 'Conservar base de conocimiento',
                    icon:
                        _draft?.vault == null && _draft?.vaultRepository == null
                        ? Icons.skip_next
                        : Icons.check,
                    filled: true,
                    onPressed: controller.busy
                        ? null
                        : () {
                            _configureVaultAfterSetup = false;
                            _reviewSubmodules();
                          },
                  ),
                if (step == 3)
                  IconAction(
                    label: 'Atrás',
                    icon: Icons.arrow_back,
                    onPressed: controller.busy
                        ? null
                        : () => setState(() {
                            _submodulesReady = false;
                            _step = widget.onFinishForVault != null ? 1 : 2;
                          }),
                  ),
                if (step == 3)
                  IconAction(
                    label: 'Continuar al workflow',
                    icon: Icons.arrow_forward,
                    filled: true,
                    onPressed: _submodulesReady
                        ? () => setState(() => _step = 4)
                        : null,
                  ),
                if (step == 4)
                  IconAction(
                    label: 'Atrás',
                    icon: Icons.arrow_back,
                    onPressed: controller.busy
                        ? null
                        : () => setState(() {
                            _editing = false;
                            _step = 3;
                          }),
                  ),
                if (step == 4)
                  IconAction(
                    label: 'Guardar configuración',
                    icon: Icons.save_outlined,
                    filled: true,
                    onPressed:
                        controller.canWrite &&
                            SaveWorkflow.validationError(statuses) == null
                        ? () async {
                            final saved = await controller.confirmSetup(
                              _draft!,
                              _localPath,
                              githubProjectNodeId: widget.githubProjectNodeId,
                            );
                            if (!context.mounted || !saved) return;
                            if (controller.localSyncWarning
                                case final warning?) {
                              await showDialog<void>(
                                context: context,
                                builder: (context) => DialogFrame(
                                  title: 'Copia local pendiente',
                                  content: Notice(
                                    title: warning,
                                    tone: StatusTone.warning,
                                  ),
                                  actions: [
                                    IconAction(
                                      label: 'Aceptar',
                                      icon: Icons.check,
                                      filled: true,
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                  ],
                                ),
                              );
                            }
                            if (!mounted) return;
                            if (_configureVaultAfterSetup &&
                                widget.onFinishForVault != null) {
                              widget.onFinishForVault!();
                            } else {
                              widget.onFinish();
                            }
                          }
                        : null,
                  ),
              ],
            ),
        ],
      );
    },
  );
}
