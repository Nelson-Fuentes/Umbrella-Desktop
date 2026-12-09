import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/error_message.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/state_card.dart';

class RemoveKnownProjectDialog extends StatefulWidget {
  const RemoveKnownProjectDialog({
    super.key,
    required this.projectName,
    required this.onConfirm,
  });

  final String projectName;
  final Future<bool> Function() onConfirm;

  @override
  State<RemoveKnownProjectDialog> createState() =>
      _RemoveKnownProjectDialogState();
}

class _RemoveKnownProjectDialogState extends State<RemoveKnownProjectDialog> {
  bool _removing = false;
  bool _failed = false;

  Future<void> _confirm() async {
    if (_removing) return;
    setState(() {
      _removing = true;
      _failed = false;
    });
    final removed = await widget.onConfirm();
    if (!mounted) return;
    if (removed) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _removing = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_removing,
    child: DialogFrame(
      title: '¿Quitar ${widget.projectName} de Umbrella?',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.sectionGap,
        children: [
          const Text(
            'Se quitarán el registro local de Umbrella y su asociación con '
            'el GitHub Project. El repositorio de GitHub, el GitHub Project, '
            'la carpeta clonada y .umbrella/config.json se conservarán.',
          ),
          if (_removing) const StateCard.loading(title: 'Quitando proyecto'),
          if (_failed)
            const ErrorMessage(
              message: 'No pudimos quitar el proyecto. Vuelve a intentarlo.',
              onRetry: null,
            ),
        ],
      ),
      actions: [
        IconAction(
          label: 'Cancelar',
          icon: Icons.close,
          onPressed: _removing ? null : () => Navigator.of(context).pop(),
        ),
        DestructiveAction(
          label: 'Quitar de Umbrella',
          icon: Icons.delete_outline,
          onPressed: _removing ? null : _confirm,
        ),
      ],
    ),
  );
}
