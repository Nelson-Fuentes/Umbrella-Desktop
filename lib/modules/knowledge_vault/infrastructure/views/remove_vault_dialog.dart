import '../../../../shared/errors/user_message.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../application/vault_removal_gateway.dart';

class RemoveVaultDialog extends StatefulWidget {
  const RemoveVaultDialog({
    super.key,
    required this.vault,
    required this.unlink,
    this.replace = false,
  });

  final VaultRemoval vault;
  final Future<void> Function() unlink;
  final bool replace;

  @override
  State<RemoveVaultDialog> createState() => _RemoveVaultDialogState();
}

class _RemoveVaultDialogState extends State<RemoveVaultDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.unlink();
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = userMessage(error);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_busy,
      child: DialogFrame(
        title: widget.replace
            ? 'Cambiar el Vault de este proyecto'
            : 'Quitar el Vault de este proyecto',
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.sectionGap,
          children: [
            Text(
              widget.vault.submodule
                  ? 'Se retirará el submódulo de la configuración de Git.'
                  : 'Se quitará el registro del Vault en la configuración del proyecto.',
            ),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WorkspaceLayout.controlGap,
                children: [
                  Text('Carpeta actual: ${widget.vault.location}'),
                  const Text(
                    'El repositorio y todas sus notas se conservarán.',
                  ),
                  const Text(
                    'Umbrella dejará de usar este Vault y sus reglas para alimentar el proyecto.',
                  ),
                  if (widget.replace)
                    Text(
                      widget.vault.submodule
                          ? 'El proyecto quedará sin Vault hasta que vincules otro en una carpeta distinta.'
                          : 'El proyecto quedará sin Vault hasta que vincules otro.',
                    )
                  else
                    const Text(
                      'Puedes volver a configurar un Vault cuando quieras.',
                    ),
                ],
              ),
            ),
            if (_busy)
              const LinearProgressIndicator(
                minHeight: WorkspaceLayout.progressHeight,
              ),
            if (_error case final error?) Notice(compact: true, title: error),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _busy ? null : _confirm,
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            child: Text(
              widget.replace ? 'Quitar y continuar' : 'Quitar el Vault',
            ),
          ),
        ],
      ),
    );
  }
}
