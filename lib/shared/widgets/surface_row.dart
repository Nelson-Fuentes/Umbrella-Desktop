import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// A row inside a surface, with a separator and optional keyboard activation.
class SurfaceRow extends StatelessWidget {
  const SurfaceRow({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(
        minHeight: WorkspaceLayout.rowMinHeight,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.brand.outline)),
      ),
      padding: const EdgeInsets.symmetric(vertical: WorkspaceLayout.gap),
      alignment: Alignment.centerLeft,
      child: child,
    );
    return onTap == null
        ? row
        : InkWell(
            onTap: onTap,
            focusColor: context.brand.primaryContainer,
            child: row,
          );
  }
}
