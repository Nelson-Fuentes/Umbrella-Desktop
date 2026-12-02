import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/login_challenge.dart';

class DeviceCodePanel extends StatelessWidget {
  const DeviceCodePanel({
    super.key,
    required this.challenge,
    required this.onOpen,
    required this.onCancel,
    required this.onSimulate,
    required this.polling,
    required this.browserFailed,
  });

  final LoginChallenge challenge;
  final VoidCallback onOpen;
  final VoidCallback onCancel;
  final VoidCallback onSimulate;
  final bool polling;
  final bool browserFailed;

  Future<void> _copy(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(label)));
  }

  @override
  Widget build(BuildContext context) {
    final code = challenge.userCode;
    final uri = challenge.verificationUri?.toString();
    final simulated = uri == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          simulated
              ? 'Inicio de sesión simulado'
              : 'Autoriza el acceso en GitHub',
          style: BrandTypography.loginTitle.copyWith(color: BrandColors.text),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        if (code != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SelectableText(
                    code,
                    maxLines: 1,
                    style: BrandTypography.loginTitle.copyWith(
                      fontSize: 32,
                      textBaseline: TextBaseline.alphabetic,
                      color: BrandColors.text,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copiar código',
                icon: const Icon(Icons.copy),
                onPressed: () => _copy(context, code, 'Código copiado'),
              ),
            ],
          ),
        if (uri != null) ...[
          const SizedBox(height: 8),
          if (browserFailed)
            Semantics(
              liveRegion: true,
              child: const Text(
                'No pudimos abrir el navegador. Abre este enlace manualmente.',
                textAlign: TextAlign.center,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  uri,
                  textAlign: TextAlign.center,
                  style: BrandTypography.body.copyWith(color: BrandColors.text),
                ),
              ),
              IconButton(
                tooltip: 'Copiar enlace',
                icon: const Icon(Icons.copy),
                onPressed: () => _copy(context, uri, 'Enlace copiado'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: simulated ? (polling ? null : onSimulate) : onOpen,
          child: Text(simulated ? 'Simular autorización' : 'Abrir GitHub'),
        ),
        if (polling) ...[
          const SizedBox(height: 20),
          const LinearProgressIndicator(
            semanticsLabel: 'Esperando autorización',
          ),
          const SizedBox(height: 8),
          const Text('Esperando autorización…'),
        ],
        TextButton(onPressed: onCancel, child: const Text('Cancelar')),
      ],
    );
  }
}
