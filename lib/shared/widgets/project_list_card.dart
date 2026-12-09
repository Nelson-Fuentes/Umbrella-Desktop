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

  static const double _iconGap = 10;
  static const double _iconSize = 18;
  static const double _actionSpacing = WorkspaceLayout.gap;
  static const double _destructiveActionWidth = 154;
  static const double _minSummaryWidth = 200;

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
      spacing: _iconGap,
      children: [
        Icon(
          Icons.folder_outlined,
          color: context.brand.primary,
          size: _iconSize,
        ),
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
      spacing: _actionSpacing,
      runSpacing: _actionSpacing,
      children: actions,
    );
    final content = Padding(
      padding: inline
          ? WorkspaceLayout.listPadding
          : WorkspaceLayout.cardPadding,
      child: LayoutBuilder(
        builder: (_, constraints) {
          if (actions.isEmpty) return summary;
          final actionsWidth =
              actions.fold<double>(
                0,
                (width, action) =>
                    width +
                    (action is DestructiveAction
                        ? _destructiveActionWidth
                        : IconAction.extent),
              ) +
              (actions.length - 1) * _actionSpacing;
          if (constraints.maxWidth < _minSummaryWidth + actionsWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WorkspaceLayout.controlGap,
              children: [summary, buttons],
            );
          }
          return Row(
            spacing: WorkspaceLayout.controlGap,
            children: [
              Expanded(child: summary),
              buttons,
            ],
          );
        },
      ),
    );
    final rowBox = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: inline
            ? WorkspaceLayout.projectRowMinHeight
            : WorkspaceLayout.rowMinHeight,
      ),
      child: content,
    );
    final row = onTap == null && tapKey == null
        ? rowBox
        : Semantics(
            button: true,
            enabled: onTap != null,
            child: InkWell(
              key: tapKey,
              borderRadius: inline ? null : radius,
              focusColor: Theme.of(context).focusColor,
              onTap: onTap,
              child: rowBox,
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
