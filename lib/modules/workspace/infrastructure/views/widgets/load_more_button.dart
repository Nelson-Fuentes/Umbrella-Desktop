import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/state_card.dart';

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
      ? StateCard.loading(title: '$label, cargando')
      : Align(
          alignment: Alignment.centerRight,
          child: IconAction(
            label: label,
            icon: Icons.keyboard_arrow_down,
            onPressed: onPressed,
          ),
        );
}
