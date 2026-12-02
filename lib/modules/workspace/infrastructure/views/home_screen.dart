import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../application/services/workspace_controller.dart';
import '../../domain/entities/project_group.dart';
import 'widgets/empty_state.dart';
import 'widgets/sidebar.dart';
import 'widgets/workspace_icon.dart';
import 'widgets/workspace_shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.displayName,
    required this.footer,
    required this.onProjects,
    required this.onProject,
    this.autofocusSearch = false,
  });

  final WorkspaceController controller;
  final String displayName;
  final Widget footer;
  final VoidCallback onProjects;
  final ValueChanged<String> onProject;
  final bool autofocusSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  var _filter = '';

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  List<ProjectGroup> _filtered(List<ProjectGroup> groups) => [
    for (final group in groups)
      ProjectGroup(
        group.id,
        group.name,
        [
          for (final project in group.projects)
            if (project.name.toLowerCase().contains(_filter)) project,
        ],
        ungrouped: group.ungrouped,
      ),
  ].where((group) => group.projects.isNotEmpty).toList();

  void _showProjects() {
    _search.clear();
    _searchFocus.unfocus();
    setState(() => _filter = '');
    widget.onProjects();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (_, _) {
      final state = widget.controller.state;
      final groups = state is WorkspaceData
          ? state.groups
          : const <ProjectGroup>[];
      final filtering = groups.isNotEmpty && _filter.isNotEmpty;
      return WorkspaceShell(
        sidebar: Sidebar(
          groups: filtering ? _filtered(groups) : groups,
          loading: state is WorkspaceLoading,
          filtering: filtering,
          selectedId: null,
          footer: widget.footer,
          onSearch: _searchFocus.requestFocus,
          onProjects: _showProjects,
          onProject: widget.onProject,
        ),
        child: LayoutBuilder(
          builder: (_, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    spacing: 28,
                    children: [
                      _Welcome(displayName: widget.displayName),
                      _buildSearch(),
                      const Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _Suggestion('Nuevo proyecto', WorkspaceGlyph.add),
                          _Suggestion(
                            'Explorar plantillas',
                            WorkspaceGlyph.book,
                          ),
                          _Suggestion('Ver documentación', WorkspaceGlyph.info),
                        ],
                      ),
                      if (state is WorkspaceEmpty) const EmptyState(),
                      if (state case WorkspaceError(
                        :final message,
                        unauthenticated: false,
                      ))
                        ErrorMessage(
                          message: message,
                          onRetry: widget.controller.load,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _buildSearch() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: BrandColors.border),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: TextField(
        controller: _search,
        focusNode: _searchFocus,
        autofocus: widget.autofocusSearch,
        onChanged: (value) =>
            setState(() => _filter = value.trim().toLowerCase()),
        style: BrandTypography.workspaceLabel(14),
        decoration: InputDecoration(
          hintText: 'Busca o crea un proyecto…',
          hintStyle: BrandTypography.workspaceLabel(
            14,
            color: BrandColors.mutedText,
          ),
          filled: true,
          fillColor: BrandColors.workspaceSurface,
          isDense: true,
          contentPadding: const EdgeInsets.fromLTRB(0, 14, 18, 14),
          prefixIconConstraints: const BoxConstraints(minWidth: 46),
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 18, right: 10),
            child: WorkspaceIcon(
              WorkspaceGlyph.search,
              size: 18,
              color: BrandColors.mutedText,
            ),
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: BrandColors.primaryHover),
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.displayName});
  final String displayName;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 10,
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
          'Hola, $displayName',
          textAlign: TextAlign.center,
          style: BrandTypography.workspaceTitle,
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          '¿En qué proyecto quieres trabajar hoy? Elige uno del panel o crea uno nuevo.',
          textAlign: TextAlign.center,
          style: BrandTypography.workspaceLabel(
            15,
            color: BrandColors.mutedText,
          ),
        ),
      ),
    ],
  );
}

class _Suggestion extends StatefulWidget {
  const _Suggestion(this.label, this.glyph);
  final String label;
  final WorkspaceGlyph glyph;

  @override
  State<_Suggestion> createState() => _SuggestionState();
}

class _SuggestionState extends State<_Suggestion> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = _hovered ? BrandColors.primary : BrandColors.text;
    return Tooltip(
      message: 'Próximamente',
      child: MouseRegion(
        cursor: SystemMouseCursors.forbidden,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Semantics(
          button: true,
          enabled: false,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _hovered ? BrandColors.primaryHover : BrandColors.border,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                WorkspaceIcon(widget.glyph, size: 15, color: color),
                Text(
                  widget.label,
                  style: BrandTypography.workspaceLabel(
                    13.5,
                    weight: 500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
