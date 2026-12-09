import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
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
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: ChatLayout.shellPadding,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ChatLayout.gap,
          children: [
            if (constraints.maxWidth >=
                ChatLayout.conversationMinWidth + ChatLayout.sidebarWidth)
              SizedBox(
                width: ChatLayout.sidebarWidth,
                child: _card(
                  context,
                  Padding(
                    padding: ChatLayout.sidebarPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: ChatLayout.brandPadding,
                          child: Row(
                            spacing: ChatLayout.gap,
                            children: [
                              SvgPicture.asset(
                                context.palette.logo,
                                height: 24,
                              ),
                              Text(
                                'Umbrella',
                                style: BrandTypography.loginTitle.copyWith(
                                  fontSize: 16,
                                  color: context.brand.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _nav(context, 'Inicio', onProjects),
                        _nav(context, 'Proyectos', onProjects),
                        Padding(
                          padding: ChatLayout.groupPadding,
                          child: Text(
                            'PROYECTO ACTIVO',
                            style: BrandTypography.caption.copyWith(
                              color: context.brand.onSurfaceVariant,
                            ),
                          ),
                        ),
                        _nav(context, 'Vista general', null, selected: true),
                        _nav(context, 'Chat', onChat),
                        _nav(context, 'Configuración', onConfigure),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _card(
                context,
                SingleChildScrollView(
                  padding: OverviewLayout.pagePadding,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: OverviewLayout.maxWidth,
                      ),
                      child: ListenableBuilder(
                        listenable: controller,
                        builder: (context, _) => FutureBuilder(
                          future: data,
                          builder: (context, snapshot) =>
                              _content(context, snapshot.data),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _nav(
    BuildContext context,
    String label,
    VoidCallback? onPressed, {
    bool selected = false,
  }) => TextButton(
    style: TextButton.styleFrom(
      alignment: Alignment.centerLeft,
      foregroundColor: context.brand.onSurface,
      disabledForegroundColor: context.brand.onSurface,
      backgroundColor: selected ? context.brand.primaryContainer : null,
    ),
    onPressed: onPressed,
    child: Text(label),
  );

  Widget _content(BuildContext context, OverviewData? data) {
    final project = controller.activeProject;
    final configuration = controller.configuration;
    if (project == null) {
      return Column(
        children: [
          Text(
            controller.loadingProjects
                ? 'Cargando proyecto…'
                : 'Sin proyecto activo',
          ),
          IconAction(
            label: 'Proyectos',
            icon: Icons.folder_outlined,
            onPressed: onProjects,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: OverviewLayout.sectionGap,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.brand.surface,
            border: Border.all(color: context.brand.outline),
            borderRadius: BorderRadius.circular(OverviewLayout.heroRadius),
          ),
          child: Padding(
            padding: OverviewLayout.heroPadding,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: OverviewLayout.sectionGap,
              runSpacing: OverviewLayout.sectionGap,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${project.owner.toUpperCase()}${configuration == null
                          ? ''
                          : configuration.specsRepository.isPrivate
                          ? ' · PRIVADO'
                          : ' · PÚBLICO'}',
                      style: BrandTypography.caption.copyWith(
                        color: context.brand.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      project.name,
                      style: BrandTypography.loginTitle.copyWith(
                        color: context.brand.onSurface,
                        fontSize: OverviewLayout.titleSize,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: ChatLayout.gap,
                  runSpacing: ChatLayout.gap,
                  children: [
                    IconAction(
                      label: 'Configuración',
                      icon: Icons.settings_outlined,
                      onPressed: onConfigure,
                    ),
                    IconAction(
                      label: 'Abrir chat →',
                      icon: Icons.chat_bubble_outline,
                      foreground: context.brand.onSurface,
                      onPressed: onChat,
                    ),
                  ],
                ),
              ],
            ),
          ),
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
                      const Text('No disponible'),
                    for (final row in data?.agents ?? [])
                      _row(context, row.title, row.detail),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section(context, 'Uso de agentes', [
                    if (data == null || data.usage.isEmpty)
                      const Text('No disponible'),
                    ..._usageWidgets(context, data?.usage ?? const []),
                  ]),
                ),
              ],
            );
          },
        ),
        _section(
          context,
          'Sesiones recientes',
          [
            if (data == null || data.sessions.isEmpty)
              Text(data == null ? 'No disponible' : 'Aún no hay sesiones'),
            for (final row in data?.sessions ?? [])
              InkWell(
                onTap: row.open,
                child: _row(context, row.title, row.detail),
              ),
          ],
          action: OutlinedButton.icon(
            label: const Text('Nueva sesión'),
            icon: const Icon(Icons.add, size: 18),
            onPressed: onNewSession,
          ),
        ),
      ],
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    List<Widget> children, {
    Widget? action,
  }) => _card(
    context,
    Padding(
      padding: OverviewLayout.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: BrandTypography.loginTitle.copyWith(
                    fontSize: 16,
                    color: context.brand.onSurface,
                  ),
                ),
              ),
              ?action,
            ],
          ),
          ...children,
        ],
      ),
    ),
  );

  Widget _row(BuildContext context, String label, String detail) => Container(
    constraints: const BoxConstraints(minHeight: OverviewLayout.rowHeight),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.brand.outline)),
    ),
    alignment: Alignment.centerLeft,
    child: Row(
      spacing: ChatLayout.gap,
      children: [
        Expanded(child: Text(label)),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: _detail(context, detail),
          ),
        ),
      ],
    ),
  );

  Widget _detail(BuildContext context, String detail) {
    final active = detail == 'Disponible' || detail == 'Vinculado';
    final text = Text(
      detail,
      style: BrandTypography.caption.copyWith(
        color: active
            ? context.brand.onPrimaryContainer
            : context.brand.onSurfaceVariant,
      ),
    );
    return active
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: context.brand.primaryContainer,
              borderRadius: ChatLayout.overlayRadius,
            ),
            child: Padding(padding: ChatLayout.selectorRowPadding, child: text),
          )
        : text;
  }

  List<Widget> _usageWidgets(BuildContext context, List<OverviewLimit> usage) {
    final byAgent = <String, List<OverviewLimit>>{};
    for (final limit in usage) {
      byAgent.putIfAbsent(limit.agent, () => []).add(limit);
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final scheme = Theme.of(context).colorScheme;
    String two(int v) => v.toString().padLeft(2, '0');
    String when(int seconds) {
      final t = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      return '${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}';
    }

    return [
      for (final entry in byAgent.entries)
        Container(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.brand.outline)),
          ),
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
                          color: limit.percent! >= 90
                              ? scheme.error
                              : limit.percent! >= 70
                              ? const Color(0xFFD99A1E)
                              : scheme.primary,
                        ),
                      ),
                    if (limit.resetAt case final at?)
                      Text(
                        'Se renueva: ${when(at)}',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                  ],
                ),
            ],
          ),
        ),
    ];
  }

  Widget _card(BuildContext context, Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.brand.surface,
      border: Border.all(color: context.brand.outline),
      borderRadius: ChatLayout.cardRadius,
      boxShadow: [WorkspaceLayout.cardShadow],
    ),
    child: child,
  );
}
