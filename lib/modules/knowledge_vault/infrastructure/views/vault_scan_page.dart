import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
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
      return PopScope(
        canPop: !scan.saving,
        child: Scaffold(
          backgroundColor: context.brand.surface,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            toolbarHeight: 44,
            title: const Text('Umbrella'),
            actions: const [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Center(child: Text('Base de conocimiento')),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    if (scan.scanning) ...[
                      const Text(
                        'El reconocimiento solo lee los archivos del Vault.',
                      ),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            spacing: 12,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                scan.cancelling
                                    ? 'Cancelando…'
                                    : scan.total == null
                                    ? 'Preparando la lectura del repositorio…'
                                    : '${scan.read} de $target notas leídas',
                              ),
                              LinearProgressIndicator(
                                value: target > 0 ? scan.read / target : null,
                                semanticsLabel: 'Progreso del reconocimiento',
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (scan.inventory case final inventory?)
                        _tree(inventory),
                    ],
                    if (summary != null) ...[
                      if (!scan.cancelled)
                        const Text(
                          'Confirma la estructura para que los agentes la respeten.',
                        ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final details = _details(summary);
                          final tree = _tree(summary);
                          if (constraints.maxWidth < 670) {
                            return Column(
                              spacing: 12,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [details, tree],
                            );
                          }
                          return Row(
                            spacing: 16,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: details),
                              Expanded(flex: 5, child: tree),
                            ],
                          );
                        },
                      ),
                    ],
                    if (scan.error case final error?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(color: context.brand.error),
                        ),
                      ),
                    if (scan.saving) const LinearProgressIndicator(),
                    const Divider(height: 1),
                    Row(
                      children: [
                        IconAction(
                          label:
                              scan.scanning ||
                                  (summary != null && !scan.cancelled)
                              ? 'Cancelar'
                              : 'Volver',
                          icon: Icons.close,
                          compact: true,
                          onPressed:
                              scan.saving || (scan.scanning && scan.cancelling)
                              ? null
                              : scan.scanning
                              ? scan.requestCancellation
                              : () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        if (summary != null && !scan.cancelled)
                          IconAction(
                            label: 'Confirmar y vincular',
                            icon: Icons.check,
                            compact: true,
                            filled: true,
                            onPressed: scan.saving ? null : _confirm,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _tree(VaultStructure summary) => Card(
    child: Column(
      children: [
        ListTile(
          leading: const Icon(Icons.account_tree_outlined),
          title: Text(scan.location.path),
        ),
        if (summary.isObsidian)
          const ListTile(
            dense: true,
            leading: Icon(Icons.folder_outlined),
            title: Text('.obsidian/'),
          ),
        for (final folder in summary.folders.entries)
          ListTile(
            dense: true,
            leading: const Icon(Icons.folder_outlined),
            title: Text(folder.key == '.' ? 'Notas en la raíz' : folder.key),
            trailing: Text('${folder.value} notas'),
          ),
      ],
    ),
  );

  Widget _details(VaultStructure summary) => Column(
    spacing: 12,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Card(
        child: Column(
          children: [
            ListTile(
              title: Text(
                summary.total == 0
                    ? 'No se encontraron notas Markdown.'
                    : '${summary.read} de ${summary.total} notas leídas',
              ),
              subtitle: Text(
                '${summary.statuses['approved']} aprobadas · '
                '${summary.statuses['draft']} pendientes · '
                '${summary.statuses['sin_estado']} sin estado',
              ),
            ),
            ListTile(
              title: Text(
                summary.isObsidian
                    ? 'Proyecto de Obsidian detectado'
                    : 'No se encontró la configuración de Obsidian.',
              ),
            ),
            if (summary.links case final links?)
              ListTile(title: Text('Enlaces: $links')),
            if (summary.names case final names?)
              ListTile(title: Text('Nombres: $names')),
            if (summary.rules.isNotEmpty)
              ListTile(
                title: Text(
                  scan.cancelled
                      ? 'Reglas encontradas'
                      : 'Se seguirán las reglas existentes',
                ),
                subtitle: Text(summary.rules.join('\n')),
              ),
          ],
        ),
      ),
      if (!scan.cancelled && summary.rules.isEmpty)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Guardar como borrador de reglas'),
          subtitle: const Text(
            'El borrador queda pendiente de aprobación. Mientras tanto se aplican las reglas de SDD Umbrella.',
          ),
          value: scan.draftRules,
          onChanged: scan.saving
              ? null
              : (value) => scan.setDraftRules(value ?? false),
        ),
    ],
  );
}
