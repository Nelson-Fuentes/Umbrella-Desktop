import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_row.dart';
import '../../application/changes_controller.dart';
import 'diff_viewer.dart';

class ChangesTab extends StatelessWidget {
  const ChangesTab({
    super.key,
    required this.controller,
    required this.colors,
    required this.session,
    this.repository,
  });

  final ChangesController controller;
  final ChatColors colors;
  final String session;
  final String? repository;

  Future<void> _approve(
    BuildContext context,
    Iterable<String> selection,
  ) async {
    final paths = selection.toList();
    final reviewed = paths.any(
      (path) => controller.drafts[path]?.reviewed == true,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DialogFrame(
        title: 'Aprobar ${paths.length} notas',
        content: reviewed
            ? const Notice(
                compact: true,
                tone: StatusTone.warning,
                title:
                    'La selección incluye notas revisadas. Confirma su aprobación.',
              )
            : const Text('Se aprobarán las notas seleccionadas.'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aprobar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await controller.approve(session, paths, confirmReviewed: reviewed);
    }
  }

  void _open(BuildContext context, SessionFileChange file) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(28),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 1050,
            height: 740,
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => DiffViewer(
                change: file,
                colors: colors,
                repository: repository,
                pendingStatus: controller.drafts[file.path]?.pending,
                onBack: () => Navigator.pop(context),
                approve:
                    controller.drafts.containsKey(file.path) &&
                        !controller.approving
                    ? () => _approve(context, [file.path])
                    : null,
                load: (mode, chunk) => switch (mode) {
                  DiffMode.inline || DiffMode.split => controller.gateway.diff(
                    session,
                    file.path,
                    mode == DiffMode.split,
                    chunk,
                  ),
                  DiffMode.preview || DiffMode.source =>
                    controller.gateway.preview(session, file.path, chunk),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final files = controller.changes;
      final drafts = controller.drafts;
      final selected = controller.selected;
      final added = files.fold(0, (sum, file) => sum + (file.added ?? 0));
      final removed = files.fold(0, (sum, file) => sum + (file.removed ?? 0));
      final partialCounts = files.any((file) => file.added == null);
      final subtitle = ChatTypography.caption.copyWith(color: colors.muted);
      return ColoredBox(
        color: colors.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
              child: Row(
                spacing: WorkspaceLayout.controlGap,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cambios de la sesión',
                          style: BrandTypography.sectionTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                        Tooltip(
                          message: partialCounts
                              ? 'Total de los archivos con recuento disponible'
                              : 'Total de líneas',
                          child: Text(
                            drafts.isEmpty
                                ? '+$added −$removed líneas'
                                : '+$added −$removed líneas · ${drafts.length} pendientes',
                            style: subtitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconAction(
                    label: 'Actualizar cambios',
                    icon: Icons.refresh,
                    compact: true,
                    borderless: true,
                    onPressed: controller.loading ? null : controller.refresh,
                  ),
                ],
              ),
            ),
            if (drafts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SurfaceRow(
                  child: Row(
                    children: [
                      Semantics(
                        label: 'Seleccionar todas las notas pendientes',
                        child: Checkbox(
                          tristate: true,
                          value: selected.isEmpty
                              ? false
                              : selected.length == drafts.length
                              ? true
                              : null,
                          onChanged: controller.approving
                              ? null
                              : (_) => controller.selectAll(
                                  selected.length != drafts.length,
                                ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${selected.length} seleccionadas',
                          style: subtitle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (controller.error case final error?)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Notice(compact: true, title: error),
              ),
            Expanded(
              child: files.isEmpty
                  ? Center(
                      child: Padding(
                        padding: WorkspaceLayout.cardPadding,
                        child: controller.loading
                            ? const StateCard.loading(
                                title: 'Actualizar cambios',
                                compact: true,
                              )
                            : const StateCard.empty(
                                title: 'Cambios de la sesión',
                                message: 'Todavía no hay archivos cambiados.',
                                compact: true,
                              ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: files.length,
                      itemBuilder: (context, index) {
                        final file = files[index];
                        final parts = file.path.split('/');
                        final (symbol, status, tone) = switch (file.state) {
                          'new' => ('N', 'Nuevo', StatusTone.success),
                          'deleted' => ('E', 'Eliminado', StatusTone.error),
                          _ => ('M', 'Modificado', StatusTone.neutral),
                        };
                        return SurfaceRow(
                          child: Row(
                            children: [
                              if (drafts.isNotEmpty)
                                Semantics(
                                  label: 'Seleccionar ${file.path}',
                                  child: Checkbox(
                                    value: selected.contains(file.path),
                                    onChanged:
                                        drafts.containsKey(file.path) &&
                                            !controller.approving
                                        ? (checked) => controller.select(
                                            file.path,
                                            checked == true,
                                          )
                                        : null,
                                  ),
                                ),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _open(context, file),
                                  borderRadius: WorkspaceLayout.actionRadius,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                      horizontal: 4,
                                    ),
                                    child: Row(
                                      spacing: WorkspaceLayout.controlGap,
                                      children: [
                                        Tooltip(
                                          message: status,
                                          child: StatusChip(
                                            label: symbol,
                                            tone: tone,
                                          ),
                                        ),
                                        Expanded(
                                          child: Tooltip(
                                            message: file.path,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  parts.last,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: ChatTypography
                                                      .emphasized
                                                      .copyWith(
                                                        color: colors.ink,
                                                      ),
                                                ),
                                                if (parts.length > 1)
                                                  Text(
                                                    parts
                                                        .take(parts.length - 1)
                                                        .join('/'),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: subtitle,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Text(
                                          file.added == null
                                              ? '—'
                                              : '+${file.added} −${file.removed}',
                                          style: BrandTypography.code.copyWith(
                                            color: colors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (controller.approvalMessage case final message?)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Notice(
                  compact: true,
                  tone: StatusTone.success,
                  title: message,
                ),
              ),
            if (drafts.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: colors.line)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WorkspaceLayout.controlGap,
                  children: [
                    FilledButton(
                      onPressed: selected.isEmpty || controller.approving
                          ? null
                          : () => _approve(context, selected),
                      child: Text(
                        selected.isEmpty
                            ? 'Aprobar seleccionadas'
                            : 'Aprobar seleccionadas (${selected.length})',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: controller.approving
                          ? null
                          : () => _approve(context, drafts.keys),
                      child: Text(
                        'Aprobar todas las pendientes (${drafts.length})',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}
