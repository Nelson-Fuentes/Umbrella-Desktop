import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../application/services/workspace_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import 'create_project_dialog.dart';
import 'widgets/load_more_button.dart';
import 'widgets/project_card.dart';

class ProjectsWorkspaceScreen extends StatefulWidget {
  const ProjectsWorkspaceScreen({
    super.key,
    required this.controller,
    required this.currentUserLogin,
    this.initialSearch = '',
    required this.onConfigureProject,
    this.addedProjectsBuilder,
  });

  final String currentUserLogin;

  final WorkspaceController controller;
  final String initialSearch;
  final ValueChanged<Project> onConfigureProject;
  final Widget Function(String search)? addedProjectsBuilder;

  @override
  State<ProjectsWorkspaceScreen> createState() =>
      _ProjectsWorkspaceScreenState();
}

class _ProjectsWorkspaceScreenState extends State<ProjectsWorkspaceScreen> {
  late final _search = TextEditingController(text: widget.initialSearch);
  final _searchFocus = FocusNode();
  final _pendingHeading = GlobalKey();
  bool _checkingProject = false;
  String? _projectError;

  @override
  void initState() {
    super.initState();
    _applyInitialSearch();
  }

  @override
  void didUpdateWidget(covariant ProjectsWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSearch != widget.initialSearch) {
      _search.text = widget.initialSearch;
      _applyInitialSearch();
    } else if (oldWidget.controller != widget.controller) {
      _applyInitialSearch();
    }
  }

  void _applyInitialSearch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.searchProjects(_search.text);
    });
  }

  void _scrollToPending() {
    final target = _pendingHeading.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _showAddProject(Project project) async {
    if (_checkingProject) return;
    final controller = widget.controller;
    final projectController = controller.projectController;
    setState(() {
      _checkingProject = true;
      _projectError = null;
    });
    try {
      final verified = await projectController.previewAddProject(
        project.nodeId,
        onUnauthenticated: controller.sessionUnavailable,
      );
      if (mounted &&
          identical(widget.controller.projectController, projectController)) {
        widget.onConfigureProject(verified);
      }
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _projectError = switch (error) {
          ProjectFailureKind.sinPermisos =>
            'Necesitas permisos de administración en GitHub para agregar este proyecto.',
          ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
          ProjectFailureKind.notFound =>
            'El proyecto ya no está disponible en GitHub.',
          _ => 'No pudimos verificar el proyecto. Vuelve a intentarlo.',
        },
      );
    } finally {
      if (mounted) setState(() => _checkingProject = false);
    }
  }

  Future<void> _showCreateProject() async {
    final controller = widget.controller;
    final projectController = controller.projectController;
    final created = await showDialog<Project>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => CreateProjectDialog(
        defaultOwner: widget.currentUserLogin,
        controller: projectController,
        onUnauthenticated: controller.sessionUnavailable,
      ),
    );

    if (!mounted ||
        !identical(widget.controller.projectController, projectController)) {
      return;
    }
    if (created != null) {
      controller.refreshProjects();
      await _showAddProject(created);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (_, _) {
      final pending = widget.controller.projectListing(
        ProjectStatus.pendienteDeAgregar,
      );
      final searching = widget.controller.projectSearchTerm.isNotEmpty;
      final pendingEmpty =
          !searching &&
          !pending.isLoading &&
          pending.error == null &&
          !pending.hasMore &&
          pending.items.isEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: WorkspaceLayout.pagePadding,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: WorkspaceLayout.maxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: WorkspaceLayout.sectionGap,
                    children: [
                      _buildSearch(),
                      if (_checkingProject)
                        const StateCard.loading(
                          title: 'Verificando permisos en GitHub',
                        ),
                      if (_projectError case final error?)
                        ErrorMessage(message: error, onRetry: null),
                      ?widget.addedProjectsBuilder?.call(
                        widget.controller.projectSearchTerm,
                      ),
                      _ProjectSection(
                        headingKey: _pendingHeading,
                        title: 'Pendientes de agregar',
                        emptyMessage:
                            'No tienes proyectos pendientes de agregar',
                        loadMoreLabel: 'Cargar más pendientes',
                        listing: pending,
                        searching: searching,
                        onAdd: _showAddProject,
                        onLoadMore: () => widget.controller.loadMoreProjects(
                          ProjectStatus.pendienteDeAgregar,
                        ),
                        emptyDetail: pendingEmpty
                            ? 'Crea un proyecto en GitHub para empezar.'
                            : null,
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
  );

  Widget _buildHeader() => ScreenHeader(
    title: 'Proyectos',
    subtitle: 'Tus proyectos Umbrella y los de GitHub pendientes de agregar.',
    actions: [
      IconAction(
        label: 'Ver pendientes de agregar',
        icon: Icons.list_alt_outlined,
        onPressed: _scrollToPending,
      ),
      Tooltip(
        message: 'Crear proyecto nuevo',
        excludeFromSemantics: true,
        child: FilledButton.icon(
          onPressed: _showCreateProject,
          icon: const Icon(Icons.add),
          label: const Text('Crear proyecto nuevo'),
        ),
      ),
    ],
  );

  Widget _buildSearch() => Semantics(
    label: 'Buscar proyectos',
    child: TextField(
      controller: _search,
      focusNode: _searchFocus,
      onChanged: widget.controller.searchProjects,
      style: BrandTypography.workspaceLabel(14),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        labelText: 'Busca un proyecto agregado o pendiente…',
      ),
    ),
  );
}

class _ProjectSection extends StatelessWidget {
  const _ProjectSection({
    this.headingKey,
    required this.title,
    required this.emptyMessage,
    required this.loadMoreLabel,
    required this.listing,
    required this.searching,
    required this.onLoadMore,
    required this.onAdd,
    this.emptyDetail,
  });

  final Key? headingKey;
  final String title;
  final String emptyMessage;
  final String loadMoreLabel;
  final ProjectGroupListing listing;
  final bool searching;
  final VoidCallback onLoadMore;
  final ValueChanged<Project> onAdd;
  final String? emptyDetail;

  @override
  Widget build(BuildContext context) {
    final projects = listing.items;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.sectionGap,
        children: [
          Semantics(
            key: headingKey,
            header: true,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  title,
                  style: BrandTypography.sectionTitle.copyWith(
                    color: context.brand.onSurface,
                  ),
                ),
                StatusChip(label: '${projects.length}'),
              ],
            ),
          ),
          if (projects.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final project in projects)
                  ProjectCard(
                    key: ValueKey(project.nodeId),
                    project: project,
                    onAdd: () => onAdd(project),
                  ),
              ],
            ),
          if (listing.isLoading && !listing.hasMore)
            StateCard.loading(title: 'Cargando $title')
          else if (listing.error case final error?)
            ErrorMessage(
              message: error.message,
              onRetry: listing.hasMore || error.unauthenticated
                  ? null
                  : onLoadMore,
            )
          else if (!listing.isLoading && projects.isEmpty)
            StateCard.empty(
              title: listing.hasMore
                  ? 'No hay proyectos para mostrar en las páginas cargadas'
                  : searching
                  ? 'Sin resultados para esta búsqueda'
                  : emptyMessage,
              message: emptyDetail,
            ),
          if (listing.hasMore)
            LoadMoreButton(
              label: loadMoreLabel,
              isLoading: listing.isLoading,
              onPressed: onLoadMore,
            ),
        ],
      ),
    );
  }
}
