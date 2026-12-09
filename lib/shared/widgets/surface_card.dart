import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = WorkspaceLayout.cardPadding,
    this.highlighted = false,
    this.elevation = 0,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlighted;
  final double elevation;

  @override
  Widget build(BuildContext context) => Material(
    color: context.brand.surface,
    elevation: elevation,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: WorkspaceLayout.cardRadius,
      side: BorderSide(
        color: highlighted ? context.brand.primary : context.brand.outline,
      ),
    ),
    child: Padding(padding: padding, child: child),
  );
}
