import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';

class DialogFrame extends StatelessWidget {
  const DialogFrame({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.width = WorkspaceLayout.dialogWidth,
    this.alignment,
    this.insetPadding = WorkspaceLayout.dialogInset,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;
  final double width;
  final Alignment? alignment;
  final EdgeInsets insetPadding;

  @override
  Widget build(BuildContext context) => Dialog(
    constraints: BoxConstraints.tightFor(width: width),
    elevation: 0,
    alignment: alignment,
    insetPadding: insetPadding,
    child: Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: title,
      explicitChildNodes: true,
      child: Padding(
        padding: WorkspaceLayout.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.sectionGap,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WorkspaceLayout.cardPadding.top,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: BrandTypography.sectionTitle.copyWith(
                          color: context.palette.ink,
                        ),
                      ),
                    ),
                    DefaultTextStyle(
                      style:
                          DialogTheme.of(context).contentTextStyle ??
                          Theme.of(context).textTheme.bodyMedium!,
                      child: content,
                    ),
                  ],
                ),
              ),
            ),
            if (actions.isNotEmpty)
              OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: WorkspaceLayout.controlGap,
                overflowSpacing: WorkspaceLayout.controlGap,
                children: actions,
              ),
          ],
        ),
      ),
    ),
  );
}
