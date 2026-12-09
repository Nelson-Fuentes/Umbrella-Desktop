import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading = const [],
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> leading;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(
      minHeight: WorkspaceLayout.pageHeaderHeight,
    ),
    padding: WorkspaceLayout.headerPadding,
    decoration: BoxDecoration(
      color: context.palette.card,
      border: Border(bottom: BorderSide(color: context.palette.line)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                maxLines: compact ? 1 : null,
                overflow: compact ? TextOverflow.ellipsis : null,
                style:
                    (compact
                            ? BrandTypography.sectionTitle
                            : BrandTypography.workspaceTitle)
                        .copyWith(color: context.palette.ink),
              ),
            ),
            if (subtitle case final description?)
              _subtitle(context, description),
          ],
        );
        final label = leading.isEmpty
            ? heading
            : Row(
                spacing: WorkspaceLayout.controlGap,
                children: [
                  ...leading,
                  Expanded(child: heading),
                ],
              );
        if (actions.isEmpty) return label;
        final buttons = Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: WorkspaceLayout.controlGap,
          runSpacing: WorkspaceLayout.controlGap,
          children: actions,
        );
        if (constraints.maxWidth < WorkspaceLayout.responsiveActionsWidth) {
          if (compact && actions.length <= 2) {
            return Row(
              spacing: WorkspaceLayout.controlGap,
              children: [
                Expanded(child: label),
                buttons,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: WorkspaceLayout.controlGap,
            children: [label, buttons],
          );
        }
        return Row(
          spacing: WorkspaceLayout.controlGap,
          children: [
            Expanded(child: label),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
              child: buttons,
            ),
          ],
        );
      },
    ),
  );

  Widget _subtitle(BuildContext context, String description) {
    final text = Text(
      description,
      maxLines: compact ? 1 : null,
      overflow: compact ? TextOverflow.ellipsis : null,
      style: BrandTypography.caption.copyWith(color: context.palette.muted),
    );
    return compact
        ? Tooltip(message: description, excludeFromSemantics: true, child: text)
        : text;
  }
}
