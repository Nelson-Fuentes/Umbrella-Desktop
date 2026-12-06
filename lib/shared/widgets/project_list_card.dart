import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';
import 'icon_action.dart';

class ProjectListCard extends StatelessWidget {
  const ProjectListCard({
    super.key,
    required this.title,
    required this.detail,
    required this.actions,
    this.active = false,
    this.onTap,
    this.tapKey,
  });

  final String title;
  final String detail;
  final List<Widget> actions;
  final bool active;
  final VoidCallback? onTap;
  final Key? tapKey;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    final summary = Row(
      spacing: 10,
      children: [
        Icon(
          Icons.insert_chart_outlined,
          color: context.brand.primary,
          size: 18,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: BrandTypography.loginTitle.copyWith(
                    fontSize: 14,
                    color: context.brand.onSurface,
                  ),
                ),
              ),
              Text(
                detail,
                style: BrandTypography.workspaceLabel(
                  12,
                  color: context.brand.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final buttons = Wrap(
      alignment: WrapAlignment.end,
      spacing: ProjectListCardAction.spacing,
      runSpacing: ProjectListCardAction.spacing,
      children: actions,
    );
    final content = Padding(
      padding: WorkspaceLayout.listPadding,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final actionsWidth =
              actions.fold<double>(
                0,
                (width, action) =>
                    width +
                    (action is DestructiveAction ? 154 : IconAction.extent),
              ) +
              (actions.length - 1) * ProjectListCardAction.spacing;
          if (constraints.maxWidth < 200 + actionsWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [summary, buttons],
            );
          }
          return Row(
            spacing: 8,
            children: [
              Expanded(child: summary),
              buttons,
            ],
          );
        },
      ),
    );
    return Material(
      color: context.brand.surface,
      elevation: 2,
      shadowColor: context.brand.onSurface.withValues(alpha: .07),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: active ? context.brand.primary : context.brand.outline,
        ),
      ),
      child: tapKey != null || onTap != null
          ? InkWell(
              key: tapKey,
              borderRadius: radius,
              onTap: onTap,
              child: content,
            )
          : content,
    );
  }
}

class ProjectListCardAction extends StatelessWidget {
  const ProjectListCardAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  static const double extent = 36;
  static const double spacing = 6;

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => IconAction(
    label: tooltip,
    onPressed: onPressed,
    icon: icon,
    filled: filled,
  );
}
