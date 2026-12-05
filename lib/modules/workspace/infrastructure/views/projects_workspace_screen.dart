import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../application/services/workspace_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import 'create_project_dialog.dart';
import 'widgets/empty_state.dart';
import 'widgets/load_more_button.dart';
import 'widgets/project_card.dart';
import 'widgets/sidebar.dart';
import 'widgets/workspace_icon.dart';
import 'widgets/workspace_shell.dart';

class ProjectsWorkspaceScreen extends StatefulWidget {
  const ProjectsWorkspaceScreen({
    super.key,
    required this.controller,
    required this.footer,
    required this.onProjects,
    required this.currentUserLogin,
    this.initialSearch = '',
    required this.onConfigureProject,
    this.addedProjectsBuilder,
  });

  final String currentUserLogin;

  final WorkspaceController controller;
  final Widget footer;
  final VoidCallback onProjects;
  final String initialSearch;
  final ValueChanged<Project> onConfigureProject;
  final Widget Function(String search, {required bool compact})?
      addedProjectsBuilder;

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
      if (mounted && identical(widget.controller.projectController, projectController)) {
        widget.onConfigureProject(verified);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _projectError = switch (error) {
        ProjectFailureKind.sinPermisos =>
          'Necesitas permisos de administración en GitHub para agregar este proyecto.',
        ProjectFailureKind.unauthenticated => 'Tu sesión ha expirado.',
        ProjectFailureKind.notFound => 'El proyecto ya no está disponible en GitHub.',
        _ => 'No pudimos verificar el proyecto. Vuelve a intentarlo.',
      });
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
      final state = widget.controller.state;
      final groups = state is WorkspaceData
          ? state.groups
          : const <ProjectGroup>[];
      final pending = widget.controller.projectListing(
        ProjectStatus.pendienteDeAgregar,
      );
      final searching = widget.controller.projectSearchTerm.isNotEmpty;
      final pendingEmpty = !searching &&
          !pending.isLoading &&
          pending.error == null &&
          !pending.hasMore &&
          pending.items.isEmpty;

      return WorkspaceShell(
        sidebar: Sidebar(
          groups: groups,
          loading: state is WorkspaceLoading,
          addedProjects: widget.addedProjectsBuilder?.call(
            widget.controller.projectSearchTerm,
            compact: true,
          ),
          footer: widget.footer,
          onProjects: widget.onProjects,
          error: state is WorkspaceError
              ? ErrorMessage(
                  message: state.message,
                  onRetry: state.unauthenticated
                      ? null
                      : widget.controller.load,
                )
              : null,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 44,
                children: [
                  _buildHeader(),
                  if (_checkingProject)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Verificando permisos en GitHub',
                    ),
                  if (_projectError case final error?)
                    ErrorMessage(message: error, onRetry: null),
                  ?widget.addedProjectsBuilder?.call(
                    widget.controller.projectSearchTerm,
                    compact: false,
                  ),
                  _ProjectSection(
                    headingKey: _pendingHeading,
                    title: 'Pendientes de agregar',
                    emptyMessage: 'No tienes proyectos pendientes de agregar',
                    loadMoreLabel: 'Cargar más pendientes',
                    listing: pending,
                    searching: searching,
                    onAdd: _showAddProject,
                    onLoadMore: () => widget.controller.loadMoreProjects(
                      ProjectStatus.pendienteDeAgregar,
                    ),
                    footer: pendingEmpty
                        ? const EmptyState(
                            message: 'Crea un proyecto en GitHub para empezar.',
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _buildHeader() => Column(
    spacing: 14,
    children: [
      SvgPicture.asset(
        'assets/brand/isotipo.svg',
        width: 44,
        height: 48,
        excludeFromSemantics: true,
      ),
      Semantics(
        header: true,
        child: Text(
          'Proyectos',
          textAlign: TextAlign.center,
          style: BrandTypography.workspaceTitle.copyWith(fontSize: 28),
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Text(
          'Busca tus proyectos Umbrella y los proyectos de GitHub pendientes de agregar.',
          textAlign: TextAlign.center,
          style: BrandTypography.body.copyWith(color: BrandColors.mutedText),
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: _buildSearch(),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          _ShortcutChip(
            label: 'Crear proyecto nuevo',
            glyph: WorkspaceGlyph.add,
            onPressed: _showCreateProject,
          ),
          _ShortcutChip(
            label: 'Ver pendientes de agregar',
            onPressed: _scrollToPending,
          ),
        ],
      ),
    ],
  );

  Widget _buildSearch() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _searchFocus.requestFocus,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: BrandColors.workspaceSurface,
        border: Border.all(color: BrandColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          spacing: 10,
          children: [
            const WorkspaceIcon(
              WorkspaceGlyph.search,
              size: 18,
              color: BrandColors.mutedText,
            ),
            Expanded(
              child: Semantics(
                label: 'Buscar proyectos',
                child: TextField(
                  controller: _search,
                  focusNode: _searchFocus,
                  onChanged: widget.controller.searchProjects,
                  style: BrandTypography.workspaceLabel(14),
                  decoration: InputDecoration(
                    hintText: 'Busca un proyecto agregado o pendiente…',
                    hintStyle: BrandTypography.workspaceLabel(
                      14,
                      color: BrandColors.mutedText,
                    ),
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({
    required this.label,
    this.glyph,
    required this.onPressed,
  });

  final String label;
  final WorkspaceGlyph? glyph;
  final VoidCallback onPressed;

  static bool _highlighted(Set<WidgetState> states) =>
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused);

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.zero),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: const WidgetStatePropertyAll(Colors.white),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            _highlighted(states) ? BrandColors.primary : BrandColors.text,
      ),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: _highlighted(states)
              ? BrandColors.primaryHover
              : BrandColors.border,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      textStyle: WidgetStatePropertyAll(
        BrandTypography.workspaceLabel(13.5, weight: 500),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (glyph case final icon?)
          Builder(
            builder: (context) => WorkspaceIcon(
              icon,
              size: 15,
              color:
                  DefaultTextStyle.of(context).style.color ?? BrandColors.text,
            ),
          ),
        Flexible(child: Text(label)),
      ],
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
    this.footer,
  });

  final Key? headingKey;
  final String title;
  final String emptyMessage;
  final String loadMoreLabel;
  final ProjectGroupListing listing;
  final bool searching;
  final VoidCallback onLoadMore;
  final ValueChanged<Project> onAdd;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    const countColor = BrandColors.mutedText;
    final projects = listing.items;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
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
                style: BrandTypography.loginTitle.copyWith(
                  fontSize: 16,
                  color: BrandColors.text,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: countColor.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Text(
                    '${projects.length}',
                    style: BrandTypography.workspaceLabel(
                      12,
                      weight: 600,
                      color: countColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final project in projects)
          ProjectCard(
            key: ValueKey(project.nodeId),
            project: project,
            onAdd: () => onAdd(project),
          ),
        if (listing.isLoading && !listing.hasMore)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  color: BrandColors.primary,
                  strokeWidth: 2,
                  semanticsLabel: 'Cargando $title',
                ),
              ),
            ),
          )
        else if (listing.error case final error?)
          ErrorMessage(
            message: error.message,
            onRetry: listing.hasMore || error.unauthenticated
                ? null
                : onLoadMore,
          )
        else if (!listing.isLoading && projects.isEmpty)
          EmptyState(
            message: listing.hasMore
                ? 'No hay proyectos para mostrar en las páginas cargadas'
                : searching
                ? 'Sin resultados para esta búsqueda'
                : emptyMessage,
          ),
        if (listing.hasMore)
          Center(
            child: LoadMoreButton(
              label: loadMoreLabel,
              isLoading: listing.isLoading,
              onPressed: onLoadMore,
            ),
          ),
        ?footer,
      ],
    );
  }
}
