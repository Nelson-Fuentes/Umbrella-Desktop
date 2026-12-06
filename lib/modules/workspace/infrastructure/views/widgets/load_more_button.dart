import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';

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
  Widget build(BuildContext context) => isLoading
      ? Semantics(
          label: '$label, cargando',
          liveRegion: true,
          child: const SizedBox.square(
            dimension: IconAction.extent,
            child: Center(
              child: SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        )
      : IconAction(
          label: label,
          icon: Icons.keyboard_arrow_down,
          onPressed: onPressed,
        );
}
