import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../../app/theme/tokens.dart';
import 'widgets/chat_markdown.dart';

class MarkdownPreview extends StatelessWidget {
  const MarkdownPreview({
    super.key,
    required this.text,
    required this.colors,
    required this.path,
    this.repository,
  });

  final String text;
  final ChatColors colors;
  final String path;
  final String? repository;

  @override
  Widget build(BuildContext context) => ChatMarkdown(
    text: text,
    colors: colors,
    preview: true,
    imageBuilder: (uri, _, alt) => _PreviewImage(
      key: ValueKey((repository, path, uri)),
      uri: uri,
      alt: alt,
      repository: repository,
      path: path,
    ),
  );
}

class _PreviewImage extends StatefulWidget {
  const _PreviewImage({
    super.key,
    required this.uri,
    required this.alt,
    required this.repository,
    required this.path,
  });

  final Uri uri;
  final String? alt;
  final String? repository;
  final String path;

  @override
  State<_PreviewImage> createState() => _PreviewImageState();
}

class _PreviewImageState extends State<_PreviewImage> {
  late final _file = _localFile();

  Future<File?> _localFile() async {
    final directory = widget.repository;
    final uri = widget.uri;
    if (directory == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        uri.path.startsWith('/')) {
      return null;
    }
    try {
      final root = await Directory(directory).resolveSymbolicLinks();
      final image = await File(
        p.join(root, p.dirname(widget.path), uri.toFilePath()),
      ).resolveSymbolicLinks();
      return p.isWithin(root, image) ? File(image) : null;
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uri = widget.uri;
    final alt = widget.alt;
    final label = alt == null || alt.isEmpty ? uri.toString() : alt;
    final fallback = Text('$label · No se pudo mostrar la imagen ($uri).');
    final svg = uri.path.toLowerCase().endsWith('.svg');
    if (const {'http', 'https'}.contains(uri.scheme) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty) {
      if (svg) {
        return SvgPicture.network(
          uri.toString(),
          semanticsLabel: label,
          errorBuilder: (_, _, _) => fallback,
        );
      }
      return Image.network(
        uri.toString(),
        semanticLabel: label,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return FutureBuilder<File?>(
      future: _file,
      builder: (_, result) {
        if (result.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final file = result.data;
        if (file == null) return fallback;
        if (svg) {
          return SvgPicture.file(file, semanticsLabel: label, errorBuilder: (_, _, _) => fallback);
        }
        return Image.file(file, semanticLabel: label, errorBuilder: (_, _, _) => fallback);
      },
    );
  }
}
