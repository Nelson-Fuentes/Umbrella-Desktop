import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({super.key, required this.sidebar, required this.child});

  final Widget sidebar;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: BrandColors.cream,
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
              child: _pane(sidebar),
            ),
            Expanded(child: _pane(child)),
          ],
        ),
      ),
    ),
  );

  Widget _pane(Widget content) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: WorkspaceLayout.paneRadius,
      boxShadow: [WorkspaceLayout.paneShadow],
    ),
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: WorkspaceLayout.paneRadius,
        side: BorderSide(color: BrandColors.border),
      ),
      child: content,
    ),
  );
}
