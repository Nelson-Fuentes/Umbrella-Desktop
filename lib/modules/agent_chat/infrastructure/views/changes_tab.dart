import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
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
      builder: (context) => AlertDialog(
        title: Text('Aprobar ${paths.length} notas'),
        content: Text(
          reviewed
              ? 'La selección incluye notas revisadas. Confirma su aprobación.'
              : 'Se aprobarán las notas seleccionadas.',
        ),
        actions: [
          TextButton(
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
      return Material(
        color: colors.card,
        borderRadius: ChatLayout.panelRadius,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cambios de la sesión',
                      style: ChatTypography.emphasized.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: partialCounts
                        ? 'Total de los archivos con recuento disponible'
                        : 'Total de líneas',
                    child: Text('+$added  −$removed', style: subtitle),
                  ),
                  IconAction(
                    label: 'Actualizar cambios',
                    icon: Icons.refresh,
                    compact: true,
                    onPressed: controller.loading ? null : controller.refresh,
                  ),
                ],
              ),
              if (drafts.isNotEmpty)
                Row(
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
                    Text('${drafts.length} pendientes', style: subtitle),
                  ],
                ),
              if (controller.error case final error?)
                Text(error, style: subtitle.copyWith(color: colors.danger)),
              Expanded(
                child: files.isEmpty
                    ? Center(
                        child: controller.loading
                            ? const CircularProgressIndicator()
                            : Text(
                                'Todavía no hay archivos cambiados.',
                                style: subtitle,
                              ),
                      )
                    : ListView.builder(
                        itemCount: files.length,
                        itemBuilder: (context, index) {
                          final file = files[index];
                          final parts = file.path.split('/');
                          final (symbol, status, tint) = switch (file.state) {
                            'new' => ('N', 'Nuevo', const Color(0xff28865c)),
                            'deleted' => ('E', 'Eliminado', colors.danger),
                            _ => ('M', 'Modificado', colors.button),
                          };
                          return Row(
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
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                      horizontal: 4,
                                    ),
                                    child: Row(
                                      spacing: 8,
                                      children: [
                                        Tooltip(
                                          message: status,
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            color: tint.withValues(alpha: .14),
                                            child: Text(
                                              symbol,
                                              style: subtitle.copyWith(
                                                color: colors.ink,
                                              ),
                                            ),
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
                                              : '+${file.added}  −${file.removed}',
                                          style: subtitle,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
              if (controller.approvalMessage case final message?)
                Text(message, style: subtitle),
              if (drafts.isNotEmpty) ...[
                const Divider(),
                FilledButton(
                  onPressed: selected.isEmpty || controller.approving
                      ? null
                      : () => _approve(context, selected),
                  child: const Text('Aprobar seleccionadas'),
                ),
                TextButton(
                  onPressed: controller.approving
                      ? null
                      : () => _approve(context, drafts.keys),
                  child: Text('Aprobar todas las pendientes (${drafts.length})'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
