import 'package:material_ui/material_ui.dart';

import 'icon_action.dart';
import 'state_card.dart';

class ErrorMessage extends StatelessWidget {
  const ErrorMessage({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => StateCard.error(
    title: message,
    actions: [
      if (onRetry != null)
        IconAction(
          label: 'Reintentar',
          icon: Icons.refresh,
          onPressed: onRetry,
        ),
    ],
  );
}
