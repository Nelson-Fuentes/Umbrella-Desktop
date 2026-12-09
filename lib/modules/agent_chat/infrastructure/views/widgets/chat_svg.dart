import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/surface_card.dart';
import 'chat_code.dart';
import 'fullscreen_media_dialog.dart';

/// Muestra un bloque ```svg como imagen, con opción de ver y copiar el código.
class ChatSvg extends StatefulWidget {
  const ChatSvg({
    super.key,
    required this.source,
    required this.colors,
    this.label = 'svg',
    this.code,
  });

  final String label;
  final String? code;

  final String source;
  final ChatColors colors;

  @override
  State<ChatSvg> createState() => _ChatSvgState();
}

class _ChatSvgState extends State<ChatSvg> {
  bool _showCode = false;
  bool _broken = false;

  // Mientras la respuesta llega por partes el SVG está incompleto.
  bool get _complete =>
      widget.source.contains('<svg') && widget.source.contains('</svg>');

  static double _aspectRatio(String source) {
    final tag = RegExp(r'<svg\b[^>]*>', dotAll: true).firstMatch(source)?[0];
    if (tag == null) return 4 / 3;
    final box = RegExp(r'viewBox\s*=\s*"([^"]+)"')
        .firstMatch(tag)?[1]
        ?.trim()
        .split(RegExp(r'[\s,]+'))
        .map(double.tryParse)
        .toList();
    double? width;
    double? height;
    if (box != null && box.length == 4) {
      width = box[2];
      height = box[3];
    } else {
      double? read(String name) {
        final raw = RegExp('\\b$name\\s*=\\s*"([0-9.]+)').firstMatch(tag)?[1];
        return raw == null ? null : double.tryParse(raw);
      }

      width = read('width');
      height = read('height');
    }
    if (width == null || height == null || width <= 0 || height <= 0) {
      return 4 / 3;
    }
    return (width / height).clamp(0.2, 6.0);
  }

  @override
  void didUpdateWidget(covariant ChatSvg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) _broken = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final showImage = _complete && !_broken && !_showCode;
    final code = ChatCode(
      source: widget.code ?? widget.source,
      language: widget.label,
      colors: colors,
    );
    final svgPicture = Semantics(
      label: 'Imagen SVG',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ColoredBox(
          // Los SVG suelen asumir fondo claro.
          color: const Color(0xFFFFFFFF),
          // Dentro de una lista el alto no está acotado: se fija con la
          // proporción del propio SVG.
          child: AspectRatio(
            aspectRatio: _aspectRatio(widget.source),
            child: SvgPicture.string(
              widget.source,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stack) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !_broken) {
                    setState(() => _broken = true);
                  }
                });
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    style: ChatTypography.section.copyWith(color: colors.muted),
                  ),
                ),
                Wrap(
                  spacing: ChatLayout.navGap,
                  children: [
                    if (_complete && !_broken)
                      IconAction(
                        label: _showCode ? 'Ver imagen' : 'Ver código',
                        icon: _showCode ? Icons.image_outlined : Icons.code,
                        compact: true,
                        borderless: true,
                        foreground: colors.ink,
                        onPressed: () => setState(() => _showCode = !_showCode),
                      ),
                    IconAction(
                      label: 'Copiar',
                      icon: Icons.copy,
                      compact: true,
                      borderless: true,
                      foreground: colors.ink,
                      onPressed: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(text: widget.code ?? widget.source),
                        ),
                      ),
                    ),
                    if (showImage)
                      IconAction(
                        label: 'Pantalla completa',
                        icon: Icons.fullscreen,
                        compact: true,
                        borderless: true,
                        foreground: colors.ink,
                        onPressed: () => showFullscreenMediaDialog(
                          context,
                          title: widget.label,
                          colors: colors,
                          copyText: widget.code ?? widget.source,
                          child: svgPicture,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: ChatLayout.lineWidth, color: colors.line),
          Padding(
            padding: const EdgeInsets.all(12),
            child: showImage ? svgPicture : code,
          ),
        ],
      ),
    );
  }
}
