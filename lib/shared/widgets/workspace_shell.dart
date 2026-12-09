import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({
    super.key,
    required this.sidebar,
    required this.child,
    this.minWidth = 0,
  });

  final Widget sidebar;
  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (constraints.maxWidth >= minWidth)
            SizedBox(width: ChatLayout.sidebarWidth, child: sidebar),
          Expanded(key: const ValueKey('workspace-content'), child: child),
        ],
      ),
    ),
  );
}
