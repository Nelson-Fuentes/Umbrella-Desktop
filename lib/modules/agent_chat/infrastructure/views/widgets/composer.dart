import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class DraftAttachments extends StatelessWidget {
  const DraftAttachments({
    super.key,
    required this.paths,
    required this.colors,
    required this.onRemove,
  });
  final List<String> paths;
  final ChatColors colors;
  final ValueChanged<String>? onRemove;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: ChatLayout.gap),
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxHeight: ChatLayout.attachmentsMaxHeight,
      ),
      child: SingleChildScrollView(
        primary: false,
        child: Wrap(
          spacing: ChatLayout.rowGap,
          runSpacing: ChatLayout.rowGap,
          children: [for (final path in paths) _chip(path)],
        ),
      ),
    ),
  );

  Widget _chip(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final picture = RegExp(
      r'\.(png|jpe?g|gif|webp)$',
      caseSensitive: false,
    ).hasMatch(name);
    return Tooltip(
      message: path,
      excludeFromSemantics: true,
      child: InputChip(
        backgroundColor: colors.card,
        side: BorderSide(color: colors.line),
        shape: const RoundedRectangleBorder(
          borderRadius: ChatLayout.controlRadius,
        ),
        avatar: Icon(
          picture ? Icons.image_outlined : Icons.description_outlined,
          color: colors.muted,
        ),
        label: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ChatTypography.navigation.copyWith(color: colors.ink),
            ),
            Text(
              picture ? 'Imagen' : 'Archivo',
              style: ChatTypography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
        deleteButtonTooltipMessage: 'Quitar $name',
        onDeleted: onRemove == null ? null : () => onRemove!(path),
      ),
    );
  }
}
