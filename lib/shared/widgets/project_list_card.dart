import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';
import 'icon_action.dart';
import 'status_chip.dart';
import 'surface_card.dart';

class ProjectListCard extends StatelessWidget {
  const ProjectListCard({
    super.key,
    required this.title,
    required this.detail,
    required this.actions,
    this.active = false,
    this.onTap,
    this.tapKey,
    this.inline = false,
  });

  final String title;
  final String detail;
  final List<Widget> actions;
  final bool active;
  final VoidCallback? onTap;
  final Key? tapKey;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    const radius = WorkspaceLayout.cardRadius;
    final summary = Row(
      spacing: 10,
      children: [
        Icon(Icons.folder_outlined, color: context.brand.primary, size: 18),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WorkspaceLayout.projectRowTextGap,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: BrandTypography.sectionTitle.copyWith(
                    color: context.brand.onSurface,
                  ),
                ),
              ),
              Wrap(
                spacing: WorkspaceLayout.gap,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    detail,
                    style: BrandTypography.caption.copyWith(
                      color: context.brand.onSurfaceVariant,
                    ),
                  ),
                  if (active)
                    const StatusChip(label: 'Activo', tone: StatusTone.success),
                ],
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
    final selectableSummary = onTap == null && tapKey == null
        ? summary
        : InkWell(
            key: tapKey,
            borderRadius: radius,
            focusColor: Theme.of(context).focusColor,
            onTap: onTap,
            child: summary,
          );
    final content = Padding(
      padding: inline
          ? WorkspaceLayout.listPadding
          : WorkspaceLayout.cardPadding,
      child: LayoutBuilder(
        builder: (_, constraints) {
          if (actions.isEmpty) return selectableSummary;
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
              children: [selectableSummary, buttons],
            );
          }
          return Row(
            spacing: 8,
            children: [
              Expanded(child: selectableSummary),
              buttons,
            ],
          );
        },
      ),
    );
    final row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: inline
              ? WorkspaceLayout.projectRowMinHeight
              : WorkspaceLayout.rowMinHeight,
        ),
        child: content,
      ),
    );
    if (inline) {
      return Material(
        color: active ? context.palette.selected : context.brand.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.palette.line)),
          ),
          child: row,
        ),
      );
    }
    return SurfaceCard(
      padding: EdgeInsets.zero,
      highlighted: active,
      child: row,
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
