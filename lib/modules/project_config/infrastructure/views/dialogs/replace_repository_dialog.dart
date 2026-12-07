import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/icon_action.dart';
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
    final action = next == null ? 'Quitar' : 'Cambiar';
    return ProjectConfigDialog(
      title: Text(
        next == null
            ? 'Quitar base de conocimiento'
            : 'Cambiar repositorio de ${role == RepositoryRole.specs ? 'especificaciones' : 'base de conocimiento'}',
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
                _repository(context, current, next == null ? null : 'Actual'),
                if (next != null) _repository(context, next, 'Nuevo'),
              ],
            ),
            Text(
              next == null
                  ? 'El trabajo vinculado a esta base de conocimiento dejará de ser accesible desde Umbrella. En GitHub no se elimina ni se modifica nada.'
                  : 'El trabajo vinculado a la configuración anterior dejará de ser accesible desde Umbrella. En GitHub no se elimina ni se modifica nada.',
            ),
          ],
        ),
      ),
      actions: [
        IconAction(
          label: 'Cancelar',
          icon: Icons.close,
          onPressed: () => Navigator.pop(context, false),
        ),
        if (next == null)
          DestructiveAction(
            label: action,
            icon: Icons.link_off,
            onPressed: () => Navigator.pop(context, true),
          )
        else
          IconAction(
            label: action,
            icon: Icons.swap_horiz,
            onPressed: () => Navigator.pop(context, true),
          ),
      ],
    );
  }

  Widget _repository(BuildContext context, String name, String? label) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.brand.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              Text(name),
            ],
          ),
        ),
      );
}
