import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../application/services/project_config_controller.dart';
import '../../../domain/entities/project_configuration.dart';
import '../dialogs/local_repository_dialog.dart';
import '../dialogs/publish_local_repo_dialog.dart';
import '../dialogs/replace_repository_dialog.dart';
import '../dialogs/select_or_create_repo_dialog.dart';
import '../widgets/repository_link_card.dart';

class RepositoriesTab extends StatelessWidget {
  const RepositoriesTab({
    super.key,
    required this.controller,
    required this.owner,
    this.addingProject = false,
    this.setupRole = RepositoryRole.specs,
    this.onSetupSelection,
    this.setupSpecs,
    this.allowKnownSpecs = false,
    this.onConfigureVault,
    this.onRemoveVault,
  });

  final ProjectConfigController controller;
  final String owner;
  final bool addingProject;
  final RepositoryRole setupRole;
  final Future<void> Function(RepositoryAddress, String?)? onSetupSelection;
  final RepositoryRef? setupSpecs;
  final bool allowKnownSpecs;
  final VoidCallback? onConfigureVault;
  final VoidCallback? onRemoveVault;

  @override
  Widget build(BuildContext context) {
    final config = controller.configuration;
    final currentSpecs = controller.activeProject?.fullName;
    final vault = config?.vault;
    // Proyectos que solo guardan la referencia antigua `vault_repository`.
    final legacy = vault == null ? config?.vaultRepository : null;
    final canWrite = controller.canWrite;
    if (addingProject) return _setupChoices(context, canWrite);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        RepositoryLinkCard(
          title: 'Repositorio de especificaciones',
          repository: config?.specsRepository,
          knownName: currentSpecs,
          actions: [
            IconAction(
              label: currentSpecs == null ? 'Vincular repositorio' : 'Cambiar',
              icon: currentSpecs == null ? Icons.link : Icons.swap_horiz,
              onPressed: canWrite
                  ? () => _select(context, RepositoryRole.specs, currentSpecs)
                  : null,
            ),
            IconAction(
              label: 'Vincular carpeta local',
              icon: Icons.folder_open_outlined,
              onPressed: canWrite
                  ? () => _local(context, RepositoryRole.specs, currentSpecs)
                  : null,
            ),
          ],
        ),
        RepositoryLinkCard(
          title: 'Base de conocimiento',
          optional: true,
          vault: vault,
          repository: vault?.submodule == true
              ? config?.vaultRepository
              : legacy,
          actions: [
            if (vault == null && legacy == null)
              Tooltip(
                message: 'Vincular base de conocimiento',
                excludeFromSemantics: true,
                child: FilledButton.icon(
                  label: const Text('Configurar'),
                  icon: const Icon(Icons.add),
                  onPressed: config != null && canWrite
                      ? onConfigureVault ??
                            () => _select(context, RepositoryRole.vault, null)
                      : null,
                ),
              )
            else
              IconAction(
                label: vault != null
                    ? 'Abrir configuración del Vault'
                    : 'Cambiar',
                icon: vault != null
                    ? Icons.settings_outlined
                    : Icons.swap_horiz,
                onPressed: config != null && (vault != null || canWrite)
                    ? onConfigureVault ??
                          (vault != null
                              ? null
                              : () => _select(
                                  context,
                                  RepositoryRole.vault,
                                  legacy?.fullName,
                                ))
                    : null,
              ),
            if (legacy != null)
              IconAction(
                label: 'Vincular carpeta local de la base de conocimiento',
                icon: Icons.folder_open_outlined,
                onPressed: canWrite
                    ? () =>
                          _local(context, RepositoryRole.vault, legacy.fullName)
                    : null,
              ),
            if (vault != null || legacy != null)
              DestructiveAction(
                label: 'Quitar',
                icon: Icons.link_off,
                onPressed: !canWrite
                    ? null
                    : vault != null
                    ? onRemoveVault
                    : () async {
                        final activeId = controller.activeProjectId;
                        if (await _confirm(context, legacy!.fullName, null) &&
                            context.mounted &&
                            controller.activeProjectId == activeId) {
                          await controller.replace(RepositoryRole.vault, null);
                        }
                      },
              ),
          ],
        ),
      ],
    );
  }

  Widget _setupChoices(BuildContext context, bool enabled) =>
      _SetupRepositories(
        key: ValueKey(setupRole),
        load: _setupRepositories,
        enabled: enabled,
        select: (repository) async => onSetupSelection?.call(repository, null),
        create: () => _create(context, setupRole, null),
        useFolder: () => _local(context, setupRole, null),
      );

  Future<List<AdminRepository>> _setupRepositories() async {
    final entries = await controller.adminRepositories();
    if (setupRole == RepositoryRole.vault) {
      return [
        for (final entry in entries)
          (
            repository: entry.repository,
            linkedAs: entry.repository.matches(setupSpecs)
                ? RepositoryRole.specs
                : null,
          ),
      ];
    }
    if (allowKnownSpecs) {
      return [
        for (final entry in entries)
          (repository: entry.repository, linkedAs: null),
      ];
    }
    final known = controller.projects
        .map((project) => project.fullName.toLowerCase())
        .toSet();
    return [
      for (final entry in entries)
        (
          repository: entry.repository,
          linkedAs: known.contains(entry.repository.fullName.toLowerCase())
              ? RepositoryRole.specs
              : entry.linkedAs,
        ),
    ];
  }

  Future<bool> _create(
    BuildContext context,
    RepositoryRole role,
    String? current,
  ) async {
    final activeId = controller.activeProjectId;
    RepositoryRef? staged;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RepositoryDraftDialog(
        title: 'Crear repositorio en GitHub',
        confirmLabel: addingProject ? 'Crear repositorio' : 'Crear y vincular',
        loadOwners: controller.destinationOwners,
        description: addingProject
            ? 'El repositorio se crea ahora y se vincula al guardar la configuración.'
            : 'Se crea en GitHub y queda vinculado de inmediato.',
        submit: (dialogContext, draft) async {
          if (!await _confirm(
                dialogContext,
                current,
                draft.address.fullName,
                role: role,
              ) ||
              controller.activeProjectId != activeId ||
              !dialogContext.mounted) {
            return null;
          }
          if (addingProject) {
            staged = await controller.createForSetup(role, draft);
            return staged != null ? '' : controller.error;
          }
          return await controller.create(role, draft) ? '' : controller.error;
        },
      ),
    );
    if (context.mounted && saved == true && staged != null) {
      await onSetupSelection?.call(staged!, null);
    }
    return saved == true;
  }

  Future<bool> _confirm(
    BuildContext context,
    String? current,
    String? next, {
    RepositoryRole role = RepositoryRole.vault,
  }) async {
    if (current == null || current.toLowerCase() == next?.toLowerCase()) {
      return true;
    }
    return await showDialog<bool>(
          context: context,
          builder: (_) => ReplaceRepositoryDialog(
            current: current,
            replacement: next,
            role: role,
          ),
        ) ??
        false;
  }

  Future<void> _select(
    BuildContext context,
    RepositoryRole role,
    String? current,
  ) async {
    final activeId = controller.activeProjectId;
    final selection = await showDialog<RepositorySelection>(
      context: context,
      builder: (_) => SelectOrCreateRepoDialog(
        loadRepositories: controller.adminRepositories,
        role: role,
        allowCreate: true,
        excluded: [
          if (role == RepositoryRole.specs)
            ...controller.projects.map(
              (project) => project.fullName.toLowerCase(),
            ),
        ],
      ),
    );
    if (!context.mounted ||
        selection == null ||
        controller.activeProjectId != activeId) {
      return;
    }

    switch (selection) {
      case ExistingRepositorySelection(:final repository):
        if (!await _confirm(
              context,
              current,
              repository.fullName,
              role: role,
            ) ||
            !context.mounted) {
          return;
        }
        if (controller.activeProjectId != activeId) return;
        current == null
            ? await controller.link(role, repository)
            : await controller.replace(role, repository);
      case CreateRepositorySelection():
        await _create(context, role, current);
    }
  }

  Future<void> _local(
    BuildContext context,
    RepositoryRole role,
    String? current,
  ) async {
    final activeId = controller.activeProjectId;
    final selection =
        await showDialog<({String path, LocalRepository repository})>(
          context: context,
          builder: (_) =>
              LocalRepositoryDialog(inspect: controller.inspectLocalRepository),
        );
    if (!context.mounted || selection == null) return;
    final (path: path, repository: repository) = selection;
    final remote = repository.remote;
    if (remote != null) {
      if (!await _confirm(context, current, remote.fullName, role: role) ||
          !context.mounted) {
        return;
      }
      if (controller.activeProjectId != activeId) return;
      if (addingProject) {
        await onSetupSelection?.call(remote, path);
      } else {
        await controller.linkLocal(role, path);
      }
    } else {
      final draft = await showDialog<RepositoryDraft>(
        context: context,
        builder: (_) => PublishLocalRepoDialog(
          loadOwners: controller.destinationOwners,
          suggestedName: repository.suggestedName,
          path: path,
          linkImmediately: !addingProject,
        ),
      );
      if (!context.mounted || draft == null) return;
      if (!await _confirm(
            context,
            current,
            draft.address.fullName,
            role: role,
          ) ||
          !context.mounted) {
        return;
      }
      if (controller.activeProjectId != activeId) return;
      RepositoryRef? staged;
      Future<bool> publish() async {
        if (!addingProject) return controller.publish(role, path, draft);
        staged = await controller.publishForSetup(role, path, draft);
        return staged != null;
      }

      var published = await publish();
      while (!published &&
          context.mounted &&
          controller.activeProjectId == activeId) {
        if (!context.mounted) break;
        final retry = await showDialog<bool>(
          context: context,
          builder: (_) => DialogFrame(
            title: 'No se pudo publicar la carpeta',
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.error case final error?) Notice(title: error),
                  const Text(
                    'La carpeta no quedó vinculada. Puedes reintentar la publicación o elegir otra opción.',
                  ),
                ],
              ),
            ),
            actions: [
              IconAction(
                label: 'Elegir otra opción',
                icon: Icons.close,
                onPressed: () => Navigator.pop(context, false),
              ),
              IconAction(
                label: 'Reintentar',
                icon: Icons.refresh,
                filled: true,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        );
        if (retry != true ||
            !context.mounted ||
            controller.activeProjectId != activeId) {
          break;
        }
        published = await publish();
      }
      if (context.mounted && published && staged != null) {
        await onSetupSelection?.call(staged!, path);
      }
    }
  }
}

class _SetupRepositories extends StatefulWidget {
  const _SetupRepositories({
    super.key,
    required this.load,
    required this.enabled,
    required this.select,
    required this.create,
    required this.useFolder,
  });
  final Future<List<AdminRepository>> Function() load;
  final bool enabled;
  final ValueChanged<RepositoryRef> select;
  final VoidCallback create;
  final VoidCallback useFolder;

  @override
  State<_SetupRepositories> createState() => _SetupRepositoriesState();
}

class _SetupRepositoriesState extends State<_SetupRepositories> {
  late var _repos = widget.load();
  int _visible = 10;
  String _search = '';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          IconAction(
            label: 'Crear repositorio nuevo',
            icon: Icons.add,
            onPressed: widget.enabled ? widget.create : null,
          ),
          IconAction(
            label: 'Usar una carpeta local',
            icon: Icons.folder_outlined,
            onPressed: widget.enabled ? widget.useFolder : null,
          ),
        ],
      ),
      TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Buscar repositorio…',
        ),
        onChanged: (value) => setState(() {
          _search = value.trim().toLowerCase();
          _visible = 10;
        }),
      ),
      FutureBuilder(
        future: _repos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return StateCard.error(
              title: snapshot.error.toString(),
              actions: [
                IconAction(
                  label: 'Reintentar',
                  icon: Icons.refresh,
                  onPressed: () => setState(() => _repos = widget.load()),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const StateCard.loading(title: 'Cargando repositorios…');
          }
          final entries = [
            for (final entry in snapshot.requireData)
              if (entry.repository.fullName.toLowerCase().contains(_search))
                entry,
          ];
          if (entries.isEmpty) {
            return StateCard.empty(
              title: _search.isEmpty
                  ? 'No hay repositorios disponibles.'
                  : 'Sin repositorios para esta búsqueda',
            );
          }
          return Column(
            spacing: 10,
            children: [
              for (final entry in entries.take(_visible))
                RepositoryLinkCard(
                  repository: entry.repository,
                  actions: [
                    if (entry.linkedAs != null)
                      const StatusChip(label: 'Ya vinculado')
                    else
                      IconAction(
                        label: 'Usar este',
                        icon: Icons.check,
                        onPressed: widget.enabled
                            ? () => widget.select(entry.repository)
                            : null,
                      ),
                  ],
                ),
              if (entries.length > _visible)
                IconAction(
                  label: 'Cargar más repositorios',
                  icon: Icons.expand_more,
                  onPressed: () => setState(() => _visible += 10),
                ),
            ],
          );
        },
      ),
    ],
  );
}
