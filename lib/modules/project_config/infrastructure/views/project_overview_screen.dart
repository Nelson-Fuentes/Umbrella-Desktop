import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../../shared/widgets/surface_row.dart';
import '../../application/services/project_config_controller.dart';

typedef OverviewRow = ({String title, String detail, VoidCallback? open});
typedef OverviewLimit = ({
  String agent,
  String group,
  String label,
  double? percent,
  int? resetAt,
});
typedef OverviewData = ({
  List<OverviewRow> agents,
  List<OverviewLimit> usage,
  List<OverviewRow> sessions,
});

class ProjectOverviewScreen extends StatelessWidget {
  const ProjectOverviewScreen({
    super.key,
    required this.controller,
    required this.data,
    required this.onProjects,
    required this.onConfigure,
    required this.onChat,
    required this.onNewSession,
  });

  final ProjectConfigController controller;
  final Future<OverviewData> data;
  final VoidCallback onProjects;
  final VoidCallback onConfigure;
  final VoidCallback onChat;
  final VoidCallback onNewSession;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => FutureBuilder(future: data, builder: _screen),
  );

  Widget _screen(BuildContext context, AsyncSnapshot<OverviewData> snapshot) {
    final project = controller.activeProject;
    final configuration = controller.configuration;
    return ColoredBox(
      color: context.palette.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: project?.title ?? 'Vista general',
            subtitle: project == null
                ? null
                : [
                    project.owner,
                    if (configuration != null)
                      configuration.specsRepository.isPrivate
                          ? 'Privado'
                          : 'Público',
                  ].join(' · '),
            actions: [
              if (project == null && controller.loadingProjects)
                IconAction(
                  label: 'Proyectos',
                  icon: Icons.folder_outlined,
                  onPressed: onProjects,
                ),
              if (project != null) ...[
                IconAction(
                  label: 'Configuración',
                  icon: Icons.settings_outlined,
                  onPressed: onConfigure,
                ),
                IconAction(
                  label: 'Abrir chat →',
                  icon: Icons.chat_bubble_outline,
                  onPressed: onChat,
                ),
                FilledButton.icon(
                  label: const Text('Nueva sesión'),
                  icon: const Icon(Icons.add),
                  onPressed: onNewSession,
                ),
              ],
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: WorkspaceLayout.pagePadding,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: WorkspaceLayout.maxWidth,
                  ),
                  child: project != null
                      ? _content(context, snapshot)
                      : controller.loadingProjects
                      ? const StateCard.loading(title: 'Cargando proyecto…')
                      : StateCard.empty(
                          title: 'Sin proyecto activo',
                          actions: [
                            OutlinedButton.icon(
                              onPressed: onProjects,
                              icon: const Icon(Icons.folder_outlined),
                              label: const Text('Proyectos'),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, AsyncSnapshot<OverviewData> snapshot) {
    final configuration = controller.configuration;
    final data = snapshot.data;
    final loading =
        snapshot.connectionState == ConnectionState.waiting && data == null;
    final limits = data?.usage ?? const <OverviewLimit>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: OverviewLayout.cardGap,
      children: [
        if (loading)
          const StateCard.loading(title: 'Cargando actividad del proyecto…'),
        if (snapshot.hasError)
          const StateCard.error(
            title: 'No se pudo cargar la actividad del proyecto.',
          ),
        for (final limit in limits.where(
          (limit) => (limit.percent ?? 0) >= OverviewLayout.usageWarning,
        ))
          Notice(
            title:
                '${limit.agent} usó el ${limit.percent!.round()} % de su cuota (${limit.label}).',
            message: limit.resetAt == null
                ? null
                : 'Se renueva: ${_resetTime(limit.resetAt!)}',
            tone: limit.percent! >= OverviewLayout.usageCritical
                ? StatusTone.error
                : StatusTone.warning,
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                ((constraints.maxWidth + OverviewLayout.cardGap) /
                        (OverviewLayout.cardWidth + OverviewLayout.cardGap))
                    .floor()
                    .clamp(1, 3);
            final width =
                (constraints.maxWidth -
                    OverviewLayout.cardGap * (columns - 1)) /
                columns;
            return Wrap(
              spacing: OverviewLayout.cardGap,
              runSpacing: OverviewLayout.cardGap,
              children: [
                SizedBox(
                  width: width,
                  child: _section(context, 'Repositorios', [
                    _row(context, 'Especificaciones', 'Vinculado'),
                    _row(
                      context,
                      'Base de conocimiento',
                      configuration?.vault != null ||
                              configuration?.vaultRepository != null
                          ? 'Vinculado'
                          : 'No disponible',
                    ),
                    for (final module in configuration?.submodules ?? [])
                      _row(context, module.name, 'Submódulo'),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section(context, 'Agentes', [
                    if (data == null || data.agents.isEmpty)
                      StateCard.empty(
                        title: loading ? 'Cargando…' : 'No disponible',
                        compact: true,
                      ),
                    for (final row in data?.agents ?? [])
                      _row(context, row.title, row.detail),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section(context, 'Uso de agentes', [
                    if (data == null || data.usage.isEmpty)
                      StateCard.empty(
                        title: loading ? 'Cargando…' : 'No disponible',
                        compact: true,
                      ),
                    ..._usageWidgets(context, limits),
                  ]),
                ),
              ],
            );
          },
        ),
        _section(context, 'Sesiones recientes', [
          if (data == null || data.sessions.isEmpty)
            StateCard.empty(
              title: loading
                  ? 'Cargando…'
                  : data == null
                  ? 'No disponible'
                  : 'Aún no hay sesiones',
              compact: true,
            ),
          for (final row in data?.sessions ?? [])
            _row(context, row.title, row.detail, onTap: row.open),
        ]),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.gap,
          children: [
            Text(title, style: BrandTypography.sectionTitle),
            ...children,
          ],
        ),
      );

  Widget _row(
    BuildContext context,
    String label,
    String detail, {
    VoidCallback? onTap,
  }) => SurfaceRow(
    onTap: onTap,
    child: Row(
      spacing: ChatLayout.gap,
      children: [
        Expanded(flex: 3, child: Text(label)),
        Flexible(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: _detail(context, detail),
          ),
        ),
      ],
    ),
  );

  Widget _detail(BuildContext context, String detail) {
    if (detail == 'Disponible' || detail == 'Vinculado') {
      return StatusChip(
        label: detail,
        tone: StatusTone.success,
        icon: Icons.check,
      );
    }
    if (detail == 'No instalado') return StatusChip(label: detail);
    return Text(
      detail,
      style: BrandTypography.caption.copyWith(color: context.palette.muted),
    );
  }

  List<Widget> _usageWidgets(BuildContext context, List<OverviewLimit> usage) {
    final byAgent = <String, List<OverviewLimit>>{};
    for (final limit in usage) {
      byAgent.putIfAbsent(limit.agent, () => []).add(limit);
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final scheme = Theme.of(context).colorScheme;

    return [
      for (final entry in byAgent.entries)
        SurfaceRow(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text(
                entry.key,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              for (final limit in entry.value)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 3,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            limit.group.isEmpty
                                ? limit.label
                                : '${limit.label} · ${limit.group}',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ),
                        Text(
                          limit.percent == null
                              ? 'No informa su uso'
                              : '${limit.percent!.round()} %',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    if (limit.percent != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (limit.percent! / 100).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: context.brand.outline,
                          color: limit.percent! >= OverviewLayout.usageCritical
                              ? scheme.error
                              : limit.percent! >= OverviewLayout.usageWarning
                              ? StatusTone.warning.colors(context.palette).$1
                              : scheme.primary,
                        ),
                      ),
                    if (limit.resetAt case final at?)
                      Text(
                        'Se renueva: ${_resetTime(at)}',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                  ],
                ),
            ],
          ),
        ),
    ];
  }

  String _resetTime(int seconds) {
    String two(int value) => value.toString().padLeft(2, '0');
    final time = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    return '${two(time.day)}/${two(time.month)} ${two(time.hour)}:${two(time.minute)}';
  }
}
