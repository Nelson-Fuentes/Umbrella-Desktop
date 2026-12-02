import 'package:material_ui/material_ui.dart';

class WorkspaceShell extends StatelessWidget {
  const WorkspaceShell({super.key, required this.sidebar, required this.child});

  final Widget sidebar;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: LayoutBuilder(
      builder: (_, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: (constraints.maxWidth - 560).clamp(240.0, 272.0).toDouble(),
            child: sidebar,
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
