import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import 'workspace_icon.dart';

class LoadMoreButton extends StatelessWidget {
  const LoadMoreButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: Semantics(
      label: isLoading ? '$label, cargando' : label,
      liveRegion: isLoading,
      child: TextButton(
        onPressed: isLoading ? null : onPressed,
        style: const ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(Colors.white),
          foregroundColor: WidgetStatePropertyAll(BrandColors.primary),
          minimumSize: WidgetStatePropertyAll(Size.zero),
          fixedSize: WidgetStatePropertyAll(Size.square(40)),
          padding: WidgetStatePropertyAll(EdgeInsets.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: BrandColors.primary)),
        ),
        child: isLoading
            ? const SizedBox.square(
                dimension: 16,
                child: ExcludeSemantics(
                  child: CircularProgressIndicator(
                    color: BrandColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              )
            : const WorkspaceIcon(
                WorkspaceGlyph.chevron,
                size: 20,
                color: BrandColors.primary,
              ),
      ),
    ),
  );
}
