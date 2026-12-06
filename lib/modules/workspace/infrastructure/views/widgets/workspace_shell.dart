import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({super.key, required this.sidebar, required this.child});

  final Widget sidebar;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: WorkspaceLayout.inset,
      child: LayoutBuilder(
        builder: (_, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.gap,
          children: [
            SizedBox(
              width: (constraints.maxWidth - 560).clamp(
                220.0,
                ChatLayout.sidebarWidth,
              ),
              child: _pane(context, sidebar),
            ),
            Expanded(child: _pane(context, child)),
          ],
        ),
      ),
    ),
  );

  Widget _pane(BuildContext context, Widget content) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.brand.surface,
      borderRadius: WorkspaceLayout.paneRadius,
      boxShadow: [WorkspaceLayout.paneShadow],
    ),
    child: Material(
      color: context.brand.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: WorkspaceLayout.paneRadius,
        side: BorderSide(color: context.brand.outline),
      ),
      child: content,
    ),
  );
}
