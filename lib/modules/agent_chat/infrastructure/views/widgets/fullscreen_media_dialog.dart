import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/screen_header.dart';
import '../../../../../shared/widgets/surface_card.dart';

void showFullscreenMediaDialog(
  BuildContext context, {
  required String title,
  required ChatColors colors,
  required Widget child,
  String? copyText,
}) {
  final theme = Theme.of(context);
  unawaited(
    showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: theme,
        child: _FullscreenMediaDialog(
          title: title,
          colors: colors,
          copyText: copyText,
          child: child,
        ),
      ),
    ),
  );
}

class _FullscreenMediaDialog extends StatefulWidget {
  const _FullscreenMediaDialog({
    required this.title,
    required this.colors,
    required this.child,
    this.copyText,
  });

  final String title;
  final ChatColors colors;
  final Widget child;
  final String? copyText;

  @override
  State<_FullscreenMediaDialog> createState() => _FullscreenMediaDialogState();
}

class _FullscreenMediaDialogState extends State<_FullscreenMediaDialog> {
  final _controller = TransformationController();
  double _scale = 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setScale(double next) {
    final clamped = next.clamp(0.5, DiagramLayout.maxZoom);
    setState(() {
      _scale = clamped;
      _controller.value = Matrix4.diagonal3Values(clamped, clamped, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return Dialog.fullscreen(
      backgroundColor: colors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            compact: true,
            title: widget.title,
            actions: [
              if (widget.copyText case final text?)
                IconAction(
                  label: 'Copiar',
                  icon: Icons.copy,
                  onPressed: () =>
                      unawaited(Clipboard.setData(ClipboardData(text: text))),
                ),
              IconAction(
                label: 'Cerrar pantalla completa',
                icon: Icons.close,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: WorkspaceLayout.pagePadding,
              child: InteractiveViewer(
                transformationController: _controller,
                minScale: 0.5,
                maxScale: DiagramLayout.maxZoom,
                onInteractionEnd: (_) => setState(
                  () => _scale = _controller.value.getMaxScaleOnAxis(),
                ),
                child: Center(child: widget.child),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Center(
              child: SurfaceCard(
                padding: WorkspaceLayout.inset,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: ChatLayout.navGap,
                  children: [
                    IconAction(
                      borderless: true,
                      label: 'Alejar',
                      icon: Icons.remove,
                      onPressed: _scale <= 0.5
                          ? null
                          : () => _setScale(_scale / DiagramLayout.zoomStep),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${(_scale * 100).round()} %',
                        textAlign: TextAlign.center,
                        style: ChatTypography.caption.copyWith(
                          color: colors.muted,
                        ),
                      ),
                    ),
                    IconAction(
                      borderless: true,
                      label: 'Acercar',
                      icon: Icons.add,
                      onPressed: _scale >= DiagramLayout.maxZoom
                          ? null
                          : () => _setScale(_scale * DiagramLayout.zoomStep),
                    ),
                    IconAction(
                      borderless: true,
                      label: 'Ajustar a la pantalla',
                      icon: Icons.fit_screen_outlined,
                      onPressed: () => _setScale(1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
