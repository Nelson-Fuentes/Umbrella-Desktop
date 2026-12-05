import 'package:material_ui/material_ui.dart';

import 'project_config_card.dart';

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
  Widget build(BuildContext context) => ProjectConfigCard(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
      child: Row(
        spacing: 10,
        children: [
          SizedBox(width: 22, child: Text('${index + 1}')),
          Expanded(
            child: Semantics(
              label: 'Nombre del estado',
              child: TextField(
                controller: name,
                readOnly: !enabled,
                onChanged: onRename,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Subir',
            onPressed: onUp,
            icon: const Icon(Icons.arrow_upward),
          ),
          IconButton(
            tooltip: 'Bajar',
            onPressed: onDown,
            icon: const Icon(Icons.arrow_downward),
          ),
          IconButton(
            tooltip: 'Eliminar estado',
            onPressed: onRemove,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    ),
  );
}
