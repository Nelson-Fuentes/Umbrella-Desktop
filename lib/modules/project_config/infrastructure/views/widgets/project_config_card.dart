import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';

class ProjectConfigCard extends StatelessWidget {
  const ProjectConfigCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: ChatLayout.cardRadius,
      boxShadow: [WorkspaceLayout.cardShadow],
    ),
    child: Card.outlined(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: context.brand.surface,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.brand.outline),
        borderRadius: ChatLayout.cardRadius,
      ),
      child: child,
    ),
  );
}
