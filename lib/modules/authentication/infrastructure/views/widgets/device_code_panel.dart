import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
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
    Notice.show(context, title: label, tone: StatusTone.success);
  }

  String _shortUri(Uri uri) {
    if (uri.host.isEmpty) return uri.toString();
    final path = uri.path == '/' ? '' : uri.path;
    return '${uri.host}$path';
  }

  @override
  Widget build(BuildContext context) {
    final code = challenge.userCode;
    final verificationUri = challenge.verificationUri;
    final uri = verificationUri?.toString();
    final shortUri = verificationUri == null
        ? null
        : _shortUri(verificationUri);
    final simulated = uri == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WorkspaceLayout.sectionGap,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.gap,
          children: [
            Semantics(
              header: true,
              child: Text(
                simulated
                    ? 'Inicio de sesión simulado'
                    : 'Autoriza el acceso en GitHub',
                style: BrandTypography.workspaceTitle.copyWith(
                  color: context.brand.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (!simulated)
              Text(
                'Copia el código, ábrelo en GitHub y pégalo para vincular tu cuenta.',
                style: BrandTypography.body.copyWith(
                  color: context.palette.muted,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
        if (code != null)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WorkspaceLayout.controlGap,
            children: [
              Text(
                '1 · Tu código',
                style: ChatTypography.section.copyWith(
                  color: context.palette.muted,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.soft,
                  border: Border.all(color: context.palette.line),
                  borderRadius: ChatLayout.buttonRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 18,
                  ),
                  child: Row(
                    spacing: WorkspaceLayout.controlGap,
                    children: [
                      const SizedBox(width: IconAction.extent),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SelectableText(
                              code,
                              maxLines: 1,
                              style:
                                  BrandTypography.workspaceLabel(
                                    34,
                                    weight: 600,
                                    color: context.brand.primary,
                                  ).copyWith(
                                    letterSpacing: 3.4,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ),
                      ),
                      Material(
                        color: context.brand.surface,
                        borderRadius: WorkspaceLayout.actionRadius,
                        child: IconAction(
                          label: 'Copiar código',
                          icon: Icons.copy,
                          onPressed: () =>
                              _copy(context, code, 'Código copiado'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        if (uri != null && shortUri != null)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WorkspaceLayout.controlGap,
            children: [
              Text(
                '2 · Pégalo en GitHub',
                style: ChatTypography.section.copyWith(
                  color: context.palette.muted,
                ),
              ),
              Row(
                spacing: WorkspaceLayout.controlGap,
                children: [
                  Expanded(
                    child: Tooltip(
                      message: 'Abrir $shortUri en el navegador',
                      excludeFromSemantics: true,
                      child: FilledButton.icon(
                        onPressed: onOpen,
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: Text(
                          'Abrir $shortUri',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: context.brand.surface,
                    borderRadius: WorkspaceLayout.actionRadius,
                    child: IconAction(
                      label: 'Copiar enlace',
                      icon: Icons.link,
                      onPressed: () => _copy(context, uri, 'Enlace copiado'),
                    ),
                  ),
                ],
              ),
              if (browserFailed)
                const Notice(
                  title:
                      'No pudimos abrir el navegador. Abre este enlace manualmente.',
                  tone: StatusTone.warning,
                ),
            ],
          ),
        if (polling)
          const StateCard.loading(
            title: 'Esperando autorización…',
            compact: true,
          ),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: WorkspaceLayout.controlGap,
          runSpacing: WorkspaceLayout.controlGap,
          children: [
            IconAction(
              label: 'Cancelar',
              icon: Icons.close,
              onPressed: onCancel,
            ),
            if (simulated)
              Tooltip(
                message: 'Simular autorización',
                excludeFromSemantics: true,
                child: FilledButton.icon(
                  onPressed: polling ? null : onSimulate,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Simular autorización'),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
