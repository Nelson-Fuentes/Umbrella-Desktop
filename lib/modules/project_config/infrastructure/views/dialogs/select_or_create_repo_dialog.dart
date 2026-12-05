import 'package:material_ui/material_ui.dart';

import 'project_config_dialog.dart';
import '../../../../../app/theme/tokens.dart';
import '../widgets/config_pill.dart';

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
  Widget build(BuildContext context) => ProjectConfigDialog(
    title: Text(
      widget.role == RepositoryRole.specs
          ? 'Seleccionar repositorio de especificaciones'
          : 'Seleccionar repositorio de Vault',
    ),
    content: SizedBox(
      width: 500,
      height: 340,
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
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(snapshot.error.toString()),
                        TextButton(
                          onPressed: () => setState(
                            () => _repositories = widget.loadRepositories(),
                          ),
                          child: const Text('Reintentar'),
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
                    child: Text('No hay repositorios disponibles.'),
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
                      selectedTileColor: BrandColors.workspaceSelected,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _selected == repository
                              ? BrandColors.primary
                              : BrandColors.border,
                        ),
                      ),
                      leading: Icon(
                        _selected == repository
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      trailing: linked
                          ? const ConfigPill('Ya vinculado')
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
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      if (widget.allowCreate)
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pop(context, const CreateRepositorySelection()),
          icon: const Icon(Icons.add),
          label: const Text('Crear repositorio'),
        ),
      FilledButton(
        onPressed: _selected == null
            ? null
            : () => Navigator.pop(
                context,
                ExistingRepositorySelection(_selected!),
              ),
        child: const Text('Continuar'),
      ),
    ],
  );
}
