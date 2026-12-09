import '../../../../shared/errors/user_message.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/notice.dart';
import '../../application/vault_feed_gateway.dart';

class CommitDialog extends StatefulWidget {
  const CommitDialog({
    super.key,
    required this.projectId,
    required this.gateway,
    required this.isSubmodule,
  });

  final String projectId;
  final VaultFeedGateway gateway;
  final bool isSubmodule;

  @override
  State<CommitDialog> createState() => _CommitDialogState();
}

class _CommitDialogState extends State<CommitDialog> {
  final _message = TextEditingController(
    text: 'Actualizar las notas del Vault',
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    try {
      final pointer = widget.isSubmodule
          ? await showDialog<bool>(
              context: context,
              builder: (context) => DialogFrame(
                title: 'Actualizar el puntero del submódulo',
                content: const Text(
                  '¿Confirmas también el commit y push del puntero del Vault en el repositorio de especificaciones?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Solo el Vault'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Actualizar puntero'),
                  ),
                ],
              ),
            )
          : false;
      if (!mounted || pointer == null) return;
      setState(() => _busy = true);
      await widget.gateway.commitVault(
        widget.projectId,
        _message.text.trim(),
        confirmPointer: pointer,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = userMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: DialogFrame(
      title: 'Guardar en Git',
      content: Column(
        spacing: WorkspaceLayout.sectionGap,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Haz un commit y un push de los cambios del Vault en la rama actual.',
          ),
          TextField(
            controller: _message,
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Mensaje del commit'),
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
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: _busy || _message.text.trim().isEmpty ? null : _save,
          child: const Text('Commit y push'),
        ),
      ],
    ),
  );
}
