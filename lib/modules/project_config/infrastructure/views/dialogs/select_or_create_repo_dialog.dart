import '../../../../../shared/errors/user_message.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';

import '../../../domain/entities/project_configuration.dart';

sealed class RepositorySelection {
  const RepositorySelection();
}

class ExistingRepositorySelection extends RepositorySelection {
  const ExistingRepositorySelection(this.repository);
  final RepositoryRef repository;
}

class CreateRepositorySelection extends RepositorySelection {
  const CreateRepositorySelection();
}

class SelectOrCreateRepoDialog extends StatefulWidget {
  const SelectOrCreateRepoDialog({
    super.key,
    required this.loadRepositories,
    required this.role,
    required this.allowCreate,
    this.excluded = const [],
  });

  final Future<List<AdminRepository>> Function() loadRepositories;
  final RepositoryRole role;
  final bool allowCreate;
  final List<String> excluded;

  @override
  State<SelectOrCreateRepoDialog> createState() =>
      _SelectOrCreateRepoDialogState();
}

class _SelectOrCreateRepoDialogState extends State<SelectOrCreateRepoDialog> {
  late Future<List<AdminRepository>> _repositories = widget.loadRepositories();
  String _search = '';
  RepositoryRef? _selected;

  @override
  Widget build(BuildContext context) => DialogFrame(
    title: widget.role == RepositoryRole.specs
        ? 'Seleccionar repositorio de especificaciones'
        : 'Seleccionar repositorio de la base de conocimiento',
    content: SizedBox(
      height: ProjectConfigLayout.repositoryPickerHeight,
      child: Column(
        spacing: 10,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Repositorios tuyos y de tus organizaciones con permiso de administración.',
            ),
          ),
          TextField(
            autofocus: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Buscar repositorio…',
            ),
            onChanged: (value) => setState(() {
              _search = value.trim().toLowerCase();
              if (_selected?.fullName.toLowerCase().contains(_search) ==
                  false) {
                _selected = null;
              }
            }),
          ),
          Expanded(
            child: FutureBuilder(
              future: _repositories,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: StateCard.loading(title: 'Cargando repositorios…'),
                  );
                }
                if (snapshot.hasError) {
                  return SingleChildScrollView(
                    child: StateCard.error(
                      title: userMessage(snapshot.error!),
                      actions: [
                        IconAction(
                          label: 'Reintentar',
                          icon: Icons.refresh,
                          onPressed: () => setState(
                            () => _repositories = widget.loadRepositories(),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final repos = snapshot.requireData.where((entry) {
                  final name = entry.repository.fullName.toLowerCase();
                  return name.contains(_search);
                }).toList();
                if (repos.isEmpty) {
                  return const Center(
                    child: StateCard.empty(
                      title: 'No hay repositorios disponibles.',
                    ),
                  );
                }
                return ListView.separated(
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemCount: repos.length,
                  itemBuilder: (_, index) {
                    final entry = repos[index];
                    final repository = entry.repository;
                    final linked =
                        entry.linkedAs != null ||
                        widget.excluded.contains(
                          repository.fullName.toLowerCase(),
                        );
                    return ListTile(
                      enabled: !linked,
                      selected: _selected == repository,
                      selectedTileColor: context.brand.primaryContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius: WorkspaceLayout.cardRadius,
                        side: BorderSide(
                          color: _selected == repository
                              ? context.brand.primary
                              : context.brand.outline,
                        ),
                      ),
                      leading: Icon(
                        _selected == repository
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      trailing: linked
                          ? const StatusChip(label: 'Ya vinculado')
                          : null,
                      title: Text(repository.fullName),
                      subtitle: Text(
                        repository.isPrivate ? 'Privado' : 'Público',
                      ),
                      onTap: linked
                          ? null
                          : () => setState(() => _selected = repository),
                    );
                  },
                );
              },
            ),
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
      if (widget.allowCreate)
        IconAction(
          label: 'Crear repositorio',
          icon: Icons.add,
          onPressed: () =>
              Navigator.pop(context, const CreateRepositorySelection()),
        ),
      IconAction(
        label: 'Continuar',
        icon: Icons.arrow_forward,
        filled: true,
        onPressed: _selected == null
            ? null
            : () => Navigator.pop(
                context,
                ExistingRepositorySelection(_selected!),
              ),
      ),
    ],
  );
}
