import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../application/services/project_config_controller.dart';

typedef OverviewRow = ({String title, String detail, VoidCallback? open});
typedef OverviewLimit = ({String label, double? percent});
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
    backgroundColor: BrandColors.cream,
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
                                ChatColors.light.logo,
                                height: 24,
                              ),
                              Text(
                                'Umbrella',
                                style: BrandTypography.loginTitle.copyWith(
                                  fontSize: 16,
                                  color: BrandColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _nav('Inicio', onProjects),
                        _nav('Proyectos', onProjects),
                        Padding(
                          padding: ChatLayout.groupPadding,
                          child: Text(
                            'PROYECTO ACTIVO',
                            style: BrandTypography.caption.copyWith(
                              color: ChatColors.light.muted,
                            ),
                          ),
                        ),
                        _nav('Vista general', null, selected: true),
                        _nav('Chat', onChat),
                        _nav('Configuración', onConfigure),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _card(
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
                              _content(snapshot.data),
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

  Widget _nav(String label, VoidCallback? onPressed, {bool selected = false}) =>
      TextButton(
        style: TextButton.styleFrom(
          alignment: Alignment.centerLeft,
          foregroundColor: BrandColors.text,
          disabledForegroundColor: BrandColors.text,
          backgroundColor: selected ? ChatColors.light.selected : null,
        ),
        onPressed: onPressed,
        child: Text(label),
      );

  Widget _content(OverviewData? data) {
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
          TextButton(onPressed: onProjects, child: const Text('Proyectos')),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: OverviewLayout.sectionGap,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: BrandColors.primary,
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
                        color: BrandColors.border,
                      ),
                    ),
                    Text(
                      project.name,
                      style: BrandTypography.loginTitle.copyWith(
                        color: Colors.white,
                        fontSize: OverviewLayout.titleSize,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: ChatLayout.gap,
                  runSpacing: ChatLayout.gap,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: BrandColors.border),
                      ),
                      onPressed: onConfigure,
                      child: const Text('Configuración'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        foregroundColor: BrandColors.text,
                        backgroundColor: BrandColors.cream,
                      ),
                      onPressed: onChat,
                      child: const Text('Abrir chat →'),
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
                  child: _section('Repositorios', [
                    _row('Especificaciones', 'Vinculado'),
                    _row(
                      'Vault',
                      configuration?.vaultRepository != null
                          ? 'Vinculado'
                          : 'No disponible',
                    ),
                    for (final module in configuration?.submodules ?? [])
                      _row(module.name, 'Submódulo'),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section('Agentes', [
                    if (data == null || data.agents.isEmpty)
                      const Text('No disponible'),
                    for (final row in data?.agents ?? [])
                      _row(row.title, row.detail),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section('Uso de Codex', [
                    if (data == null || data.usage.isEmpty)
                      const Text('No disponible'),
                    for (final limit in data?.usage ?? []) ...[
                      _row(
                        limit.label,
                        limit.percent == null
                            ? 'No disponible'
                            : '${limit.percent!.round()} %',
                      ),
                      if (limit.percent case final percent?)
                        LinearProgressIndicator(
                          minHeight: ChatLayout.usageBarHeight,
                          value: (percent / 100).clamp(0, 1),
                          color: percent >= 80
                              ? BrandColors.accent
                              : BrandColors.primaryHover,
                          backgroundColor: ChatColors.light.selected,
                          borderRadius: ChatLayout.overlayRadius,
                        ),
                    ],
                  ]),
                ),
              ],
            );
          },
        ),
        _section(
          'Sesiones recientes',
          [
            if (data == null || data.sessions.isEmpty)
              Text(data == null ? 'No disponible' : 'Aún no hay sesiones'),
            for (final row in data?.sessions ?? [])
              InkWell(onTap: row.open, child: _row(row.title, row.detail)),
          ],
          action: TextButton(
            onPressed: onNewSession,
            child: const Text('+ Nueva sesión'),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> children, {Widget? action}) =>
      _card(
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
                        color: BrandColors.text,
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

  Widget _row(String label, String detail) => Container(
    constraints: const BoxConstraints(minHeight: OverviewLayout.rowHeight),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: BrandColors.border)),
    ),
    alignment: Alignment.centerLeft,
    child: Row(
      spacing: ChatLayout.gap,
      children: [
        Expanded(child: Text(label)),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: _detail(detail),
          ),
        ),
      ],
    ),
  );

  Widget _detail(String detail) {
    final active = detail == 'Disponible' || detail == 'Vinculado';
    final text = Text(
      detail,
      style: BrandTypography.caption.copyWith(
        color: active ? Colors.white : ChatColors.light.muted,
      ),
    );
    return active
        ? DecoratedBox(
            decoration: const BoxDecoration(
              color: BrandColors.primary,
              borderRadius: ChatLayout.overlayRadius,
            ),
            child: Padding(padding: ChatLayout.selectorRowPadding, child: text),
          )
        : text;
  }

  Widget _card(Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: BrandColors.border),
      borderRadius: BorderRadius.circular(OverviewLayout.cardRadius),
    ),
    child: child,
  );
}
