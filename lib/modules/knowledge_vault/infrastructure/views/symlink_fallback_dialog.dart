import 'package:material_ui/material_ui.dart';

class SymlinkFallbackDialog extends StatelessWidget {
  const SymlinkFallbackDialog({
    super.key,
    required this.primary,
    required this.secondary,
  });

  final String primary;
  final String secondary;

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: const Icon(Icons.link_off),
    title: const Text('Este equipo no admite enlaces simbólicos'),
    content: SizedBox(
      width: 460,
      child: Text(
        '$secondary no puede apuntar a $primary en este equipo. '
        'Umbrella puede mantener dos copias y actualizar ambas al guardar. '
        'Si una edición externa las deja distintas, te avisará al abrir la mezcla.',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('Cancelar'),
      ),
      FilledButton.icon(
        onPressed: () => Navigator.of(context).pop(true),
        icon: const Icon(Icons.sync),
        label: const Text('Mantener sincronizados'),
      ),
    ],
  );
}
