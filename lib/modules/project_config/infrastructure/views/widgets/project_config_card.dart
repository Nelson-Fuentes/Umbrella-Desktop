import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';

class ProjectConfigCard extends StatelessWidget {
  const ProjectConfigCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: BrandColors.workspaceCardBackground,
    surfaceTintColor: Colors.transparent,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: BrandColors.workspaceCardBorder),
      borderRadius: BorderRadius.all(Radius.circular(14)),
    ),
    child: child,
  );
}
