import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../application/services/project_controller.dart';
import '../../application/services/workspace_controller.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_group.dart';
import '../../domain/enums/project_status.dart';
import '../../domain/repositories/project_repository.dart';
import 'widgets/sidebar.dart';
import 'widgets/workspace_shell.dart';

class ProjectScreen extends StatefulWidget {
  const ProjectScreen({
    super.key,
    required this.projectId,
    required this.repository,
    required this.workspace,
    required this.footer,
    required this.onUnauthenticated,
    required this.onHome,
    required this.onSearch,
    required this.onProject,
  });

  final String projectId;
  final ProjectRepository repository;
  final WorkspaceController workspace;
  final Widget footer;
  final VoidCallback onUnauthenticated;
  final VoidCallback onHome;
  final VoidCallback onSearch;
  final ValueChanged<String> onProject;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  late final _project = ProjectController(widget.repository);
  late Future<Project> _detail;

  @override
  void initState() {
    super.initState();
    _detail = _loadDetail();
  }

  @override
  void didUpdateWidget(ProjectScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId) _detail = _loadDetail();
  }

  Future<Project> _loadDetail() => _project.load(
    widget.projectId,
    onUnauthenticated: () {
      if (mounted) widget.onUnauthenticated();
    },
  );

  @override
  Widget build(BuildContext context) => WorkspaceShell(
    sidebar: ListenableBuilder(
      listenable: widget.workspace,
      builder: (_, _) {
        final state = widget.workspace.state;
        return Sidebar(
          groups: state is WorkspaceData ? state.groups : const <ProjectGroup>[],
          loading: state is WorkspaceLoading,
          filtering: false,
          selectedId: widget.projectId,
          footer: widget.footer,
          onSearch: widget.onSearch,
          onProjects: widget.onHome,
          onProject: widget.onProject,
          error: switch (state) {
            WorkspaceError(:final message, unauthenticated: false) =>
              ErrorMessage(message: message, onRetry: widget.workspace.load),
            _ => null,
          },
        );
      },
    ),
    child: FutureBuilder<Project>(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Cargando proyecto'),
          );
        }
        final project = snapshot.data;
        final error = snapshot.error;
        if (error == ProjectFailureKind.unauthenticated) {
          return const SizedBox.shrink();
        }
        final notFound = error == ProjectFailureKind.notFound;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 28,
                  children: [
                    if (!notFound)
                      TextButton.icon(
                        onPressed: widget.onHome,
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Volver'),
                      ),
                    if (project != null)
                      _ProjectDetail(project)
                    else if (notFound) ...[
                      Text(
                        'Proyecto no encontrado',
                        style: BrandTypography.workspaceTitle,
                      ),
                      TextButton(
                        onPressed: widget.onHome,
                        child: const Text('Ir a Inicio'),
                      ),
                    ] else ...[
                      Text(
                        'No pudimos cargar el proyecto',
                        style: BrandTypography.workspaceLabel(15),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _detail = _loadDetail()),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _ProjectDetail extends StatelessWidget {
  const _ProjectDetail(this.project);

  final Project project;

  @override
  Widget build(BuildContext context) {
    final status = switch (project.status) {
      ProjectStatus.active => 'Activo',
      ProjectStatus.paused => 'En pausa',
      ProjectStatus.archived => 'Archivado',
    };
    final date = project.lastActivity.toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');
    final activity = '$day/$month/$year';
    final descriptionStyle = BrandTypography.workspaceLabel(
      15,
      color: BrandColors.mutedText,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Semantics(
          header: true,
          child: Text(project.name, style: BrandTypography.workspaceTitle),
        ),
        if (project.description.isNotEmpty)
          Text(project.description, style: descriptionStyle),
        Text('Estado: $status', style: descriptionStyle),
        Text('Última actividad: $activity', style: descriptionStyle),
      ],
    );
  }
}
