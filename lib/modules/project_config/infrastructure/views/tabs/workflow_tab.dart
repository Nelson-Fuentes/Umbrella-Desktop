import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/typography.dart';
import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../application/usecases/save_workflow.dart';
import '../../../domain/entities/project_configuration.dart';
import '../widgets/workflow_status_row.dart';

class WorkflowTab extends StatefulWidget {
  const WorkflowTab({
    super.key,
    required this.statuses,
    required this.enabled,
    required this.onRestore,
    required this.onChanged,
  });

  final List<WorkflowStatus> statuses;
  final bool enabled;
  final Future<List<WorkflowStatus>?> Function() onRestore;
  final ValueChanged<List<WorkflowStatus>> onChanged;

  @override
  State<WorkflowTab> createState() => _WorkflowTabState();
}

class _WorkflowTabState extends State<WorkflowTab>
    with AutomaticKeepAliveClientMixin {
  late List<_StatusDraft> _rows = widget.statuses
      .map(_StatusDraft.fromStatus)
      .toList();

  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(WorkflowTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(widget.statuses, _statuses)) {
      _replaceRows(widget.statuses);
    }
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.name.dispose();
    }
    super.dispose();
  }

  void _replaceRows(List<WorkflowStatus> statuses) {
    final oldRows = _rows;
    _rows = statuses.map(_StatusDraft.fromStatus).toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in oldRows) {
        row.name.dispose();
      }
    });
  }

  void _remove(int index) {
    final row = _rows[index];
    _edit(() => _rows.removeAt(index));
    WidgetsBinding.instance.addPostFrameCallback((_) => row.name.dispose());
  }

  void _edit(VoidCallback edit) {
    setState(edit);
    widget.onChanged(_statuses);
  }

  List<WorkflowStatus> get _statuses => [
    for (final (index, row) in _rows.indexed)
      (name: row.name.text, order: index, colorHex: row.colorHex),
  ];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final statuses = _statuses;
    final error = SaveWorkflow.validationError(statuses);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.controlGap,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  Text(
                    'Estados del workflow',
                    style: BrandTypography.sectionTitle,
                  ),
                  StatusChip(label: '${statuses.length}'),
                ],
              ),
              IconAction(
                label: 'Restaurar estados SDD Umbrella',
                icon: Icons.restore,
                onPressed: widget.enabled
                    ? () async {
                        final defaults = await widget.onRestore();
                        if (mounted && defaults != null) {
                          _edit(() => _replaceRows(defaults));
                        }
                      }
                    : null,
              ),
            ],
          ),
          for (final (index, row) in _rows.indexed)
            WorkflowStatusRow(
              key: ObjectKey(row),
              index: index,
              name: row.name,
              enabled: widget.enabled,
              onRename: widget.enabled ? (_) => _edit(() {}) : null,
              onUp: widget.enabled && index > 0
                  ? () => _edit(
                      () => _rows.insert(index - 1, _rows.removeAt(index)),
                    )
                  : null,
              onDown: widget.enabled && index + 1 < _rows.length
                  ? () => _edit(
                      () => _rows.insert(index + 1, _rows.removeAt(index)),
                    )
                  : null,
              onRemove: widget.enabled ? () => _remove(index) : null,
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: IconAction(
              label: 'Agregar estado',
              icon: Icons.add,
              onPressed: widget.enabled
                  ? () => _edit(() => _rows.add(_StatusDraft('')))
                  : null,
            ),
          ),
          if (error != null) Notice(title: error),
        ],
      ),
    );
  }
}

class _StatusDraft {
  _StatusDraft(String text, [this.colorHex])
    : name = TextEditingController(text: text);
  _StatusDraft.fromStatus(WorkflowStatus status)
    : this(status.name, status.colorHex);

  final TextEditingController name;
  final String? colorHex;
}
