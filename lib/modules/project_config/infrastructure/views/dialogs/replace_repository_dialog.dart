import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import 'project_config_dialog.dart';
import '../../../domain/entities/project_configuration.dart';

class ReplaceRepositoryDialog extends StatelessWidget {
  const ReplaceRepositoryDialog({
    super.key,
    required this.current,
    this.replacement,
    this.role = RepositoryRole.vault,
  });

  final String current;
  final String? replacement;
  final RepositoryRole role;

  @override
  Widget build(BuildContext context) {
    final next = replacement;
    final action = next == null ? 'Desvincular' : 'Reemplazar';
    return ProjectConfigDialog(
      title: Text(
        next == null
            ? 'Desvincular Vault'
            : 'Reemplazar repositorio de ${role == RepositoryRole.specs ? 'especificaciones' : 'Vault'}',
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            if (next != null)
              const Text(
                '¿Seguro que quieres cambiar el repositorio vinculado?',
              ),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _repository(current, next == null ? null : 'Actual'),
                if (next != null) _repository(next, 'Nuevo'),
              ],
            ),
            Text(
              next == null
                  ? 'El trabajo vinculado a este Vault dejará de ser accesible desde Umbrella. En GitHub no se elimina ni se modifica nada.'
                  : 'El trabajo vinculado a la configuración anterior dejará de ser accesible desde Umbrella. En GitHub no se elimina ni se modifica nada.',
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFB0002A),
            side: const BorderSide(color: Color(0xFFB0002A)),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    );
  }

  Widget _repository(String name, String? label) => DecoratedBox(
    decoration: BoxDecoration(
      color: BrandColors.cream,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(name),
        ],
      ),
    ),
  );
}
