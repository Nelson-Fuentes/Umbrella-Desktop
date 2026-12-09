import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../../../shared/widgets/surface_row.dart';
import '../../application/vault_scan_controller.dart';
import '../../domain/vault_structure.dart';

class VaultScanPage extends StatefulWidget {
  const VaultScanPage({super.key, required this.controller});

  final VaultScanController controller;

  @override
  State<VaultScanPage> createState() => _VaultScanPageState();
}

class _VaultScanPageState extends State<VaultScanPage> {
  VaultScanController get scan => widget.controller;

  @override
  void initState() {
    super.initState();
    scan.start();
  }

  @override
  void dispose() {
    scan.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (await scan.confirm() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: scan,
    builder: (context, _) {
      final summary = scan.result;
      final target = math.min(scan.total ?? 0, 500);
      final title = switch ((scan.scanning, scan.cancelled, summary != null)) {
        (true, _, _) => 'Reconociendo la estructura…',
        (_, true, _) => 'Reconocimiento cancelado',
        (_, _, true) => 'Estructura detectada',
        _ => 'No se pudo reconocer el Vault',
      };
      final subtitle = scan.scanning
          ? 'El reconocimiento solo lee los archivos del Vault.'
          : summary != null && !scan.cancelled
          ? 'Confirma la estructura para que los agentes la respeten.'
          : null;
      return PopScope(
        canPop: !scan.saving,
        child: Scaffold(
          backgroundColor: context.palette.background,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: title,
                subtitle: subtitle,
                actions: [
                  IconAction(
                    label: scan.scanning || (summary != null && !scan.cancelled)
                        ? 'Cancelar'
                        : 'Volver',
                    icon: Icons.close,
                    onPressed: scan.saving || (scan.scanning && scan.cancelling)
                        ? null
                        : scan.scanning
                        ? scan.requestCancellation
                        : () => Navigator.of(context).pop(),
                  ),
                  if (summary != null && !scan.cancelled)
                    Tooltip(
                      message: 'Confirmar y vincular',
                      child: FilledButton.icon(
                        onPressed: scan.saving ? null : _confirm,
                        icon: const Icon(Icons.check),
                        label: const Text('Confirmar y vincular'),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: WorkspaceLayout.pagePadding,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: WorkspaceLayout.maxWidth,
                      ),
                      child: Column(
                        spacing: WorkspaceLayout.sectionGap,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (scan.scanning) ...[
                            StateCard.loading(
                              title: scan.cancelling
                                  ? 'Cancelando…'
                                  : scan.total == null
                                  ? 'Preparando la lectura del repositorio…'
                                  : '${scan.read} de $target notas leídas',
                              message: 'Progreso del reconocimiento',
                              progress: target > 0 ? scan.read / target : null,
                            ),
                            if (scan.inventory case final inventory?)
                              _tree(inventory),
                          ],
                          if (summary != null)
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final details = _details(summary);
                                final tree = _tree(summary);
                                if (constraints.maxWidth < 670) {
                                  return Column(
                                    spacing: WorkspaceLayout.sectionGap,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [details, tree],
                                  );
                                }
                                return Row(
                                  spacing: WorkspaceLayout.sectionGap,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 6, child: details),
                                    Expanded(flex: 5, child: tree),
                                  ],
                                );
                              },
                            ),
                          if (scan.error case final error?)
                            Notice(title: error),
                          if (scan.saving)
                            const LinearProgressIndicator(
                              minHeight: WorkspaceLayout.progressHeight,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _tree(VaultStructure summary) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: WorkspaceLayout.gap),
          child: Row(
            spacing: WorkspaceLayout.controlGap,
            children: [
              Icon(
                Icons.account_tree_outlined,
                size: ChatLayout.iconSize,
                color: context.palette.muted,
              ),
              Expanded(
                child: Text(scan.location.path, style: BrandTypography.code),
              ),
            ],
          ),
        ),
        if (summary.isObsidian)
          SurfaceRow(
            child: Row(
              spacing: WorkspaceLayout.controlGap,
              children: [
                Icon(
                  Icons.folder_outlined,
                  size: ChatLayout.iconSize,
                  color: context.palette.muted,
                ),
                const Expanded(
                  child: Text('.obsidian/', style: BrandTypography.code),
                ),
              ],
            ),
          ),
        for (final folder in summary.folders.entries)
          SurfaceRow(
            child: Row(
              spacing: WorkspaceLayout.controlGap,
              children: [
                Icon(
                  Icons.folder_outlined,
                  size: ChatLayout.iconSize,
                  color: context.palette.muted,
                ),
                Expanded(
                  child: Text(
                    folder.key == '.' ? 'Notas en la raíz' : folder.key,
                    style: BrandTypography.code,
                  ),
                ),
                Text(
                  '${folder.value} notas',
                  style: BrandTypography.caption.copyWith(
                    color: context.palette.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _details(VaultStructure summary) => Column(
    spacing: WorkspaceLayout.sectionGap,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: WorkspaceLayout.gap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WorkspaceLayout.gap / 2,
                children: [
                  Text(
                    summary.total == 0
                        ? 'No se encontraron notas Markdown.'
                        : '${summary.read} de ${summary.total} notas leídas',
                    style: BrandTypography.sectionTitle,
                  ),
                  Text(
                    '${summary.statuses['approved']} aprobadas · '
                    '${summary.statuses['draft']} pendientes · '
                    '${summary.statuses['sin_estado']} sin estado',
                    style: BrandTypography.caption.copyWith(
                      color: context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            SurfaceRow(
              child: Text(
                summary.isObsidian
                    ? 'Proyecto de Obsidian detectado'
                    : 'No se encontró la configuración de Obsidian.',
              ),
            ),
            if (summary.links case final links?)
              SurfaceRow(child: Text('Enlaces: $links')),
            if (summary.names case final names?)
              SurfaceRow(child: Text('Nombres: $names')),
            if (summary.rules.isNotEmpty)
              SurfaceRow(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: WorkspaceLayout.gap / 2,
                  children: [
                    Text(
                      scan.cancelled
                          ? 'Reglas encontradas'
                          : 'Se seguirán las reglas existentes',
                      style: BrandTypography.sectionTitle,
                    ),
                    Text(
                      summary.rules.join('\n'),
                      style: BrandTypography.caption.copyWith(
                        color: context.palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (!scan.cancelled && summary.rules.isEmpty)
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: CheckboxListTile(
            title: const Text('Guardar como borrador de reglas'),
            subtitle: const Text(
              'El borrador queda pendiente de aprobación. Mientras tanto se aplican las reglas de SDD Umbrella.',
            ),
            value: scan.draftRules,
            onChanged: scan.saving
                ? null
                : (value) => scan.setDraftRules(value ?? false),
          ),
        ),
    ],
  );
}
