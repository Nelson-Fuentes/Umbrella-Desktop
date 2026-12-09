import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_row.dart';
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
    return DialogFrame(
      title: next == null
          ? 'Quitar base de conocimiento'
          : 'Cambiar repositorio de ${role == RepositoryRole.specs ? 'especificaciones' : 'base de conocimiento'}',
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
            _repository(current, next == null ? null : 'Actual'),
            if (next != null) _repository(next, 'Nuevo'),
            Notice(
              tone: StatusTone.warning,
              title: next == null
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

  Widget _repository(String name, String? label) => SurfaceRow(
    child: Row(
      spacing: WorkspaceLayout.controlGap,
      children: [
        if (label != null)
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        Expanded(child: Text(name)),
      ],
    ),
  );
}
