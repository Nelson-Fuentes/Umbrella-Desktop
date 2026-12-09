import 'package:material_ui/material_ui.dart';
import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/surface_row.dart';

class WorkflowStatusRow extends StatelessWidget {
  const WorkflowStatusRow({
    super.key,
    required this.index,
    required this.name,
    required this.enabled,
    this.onUp,
    this.onDown,
    this.onRemove,
    this.onRename,
  });

  final int index;
  final TextEditingController name;
  final bool enabled;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onRemove;
  final ValueChanged<String>? onRename;

  @override
  Widget build(BuildContext context) => SurfaceRow(
    child: Row(
      spacing: WorkspaceLayout.controlGap,
      children: [
        SizedBox(width: 22, child: Text('${index + 1}')),
        Expanded(
          child: Semantics(
            label: 'Nombre del estado',
            child: TextField(
              controller: name,
              readOnly: !enabled,
              onChanged: onRename,
              decoration: const InputDecoration(labelText: 'Nombre del estado'),
            ),
          ),
        ),
        IconAction(
          compact: true,
          label: 'Subir',
          onPressed: onUp,
          icon: Icons.arrow_upward,
        ),
        IconAction(
          compact: true,
          label: 'Bajar',
          onPressed: onDown,
          icon: Icons.arrow_downward,
        ),
        IconAction(
          compact: true,
          label: 'Eliminar',
          foreground: context.brand.error,
          onPressed: onRemove,
          icon: Icons.delete_outline,
        ),
      ],
    ),
  );
}
