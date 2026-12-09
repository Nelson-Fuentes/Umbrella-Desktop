import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/tokens.dart';

/// Botón de acción solo con icono (36x36, o 30x30 en barras) con tooltip y
/// semántica con el texto original de la acción.
class IconAction extends StatelessWidget {
  const IconAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.compact = false,
    this.foreground,
    this.border,
    this.selected = false,
    this.borderless = false,
  }) : glyph = null;

  const IconAction.custom({
    super.key,
    required this.label,
    required Widget this.glyph,
    required this.onPressed,
    this.filled = false,
    this.compact = false,
    this.foreground,
    this.border,
    this.selected = false,
    this.borderless = false,
  }) : icon = null;

  static const double extent = WorkspaceLayout.actionHeight;
  static const double compactExtent = WorkspaceLayout.compactActionHeight;

  final String label;
  final IconData? icon;
  final Widget? glyph;
  final bool selected;
  final bool borderless;
  final VoidCallback? onPressed;
  final bool filled;
  final bool compact;
  final Color? foreground;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final size = compact ? compactExtent : extent;
    final scheme = Theme.of(context).colorScheme;
    final fg = foreground ?? (filled ? scheme.onPrimary : scheme.onSurface);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      selected: selected ? true : null,
      onTap: onPressed,
      enabled: onPressed != null,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: glyph ?? Icon(icon, size: compact ? 16 : 18),
        style: visibleButtonFocus(
          IconButton.styleFrom(
            minimumSize: Size.zero,
            fixedSize: Size.square(size),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: fg,
            backgroundColor: filled
                ? scheme.primary
                : selected
                ? scheme.primaryContainer
                : Colors.transparent,
            disabledBackgroundColor: filled
                ? scheme.surfaceContainerHighest
                : Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: WorkspaceLayout.actionRadius,
            ),
          ),
          filled ? scheme.onPrimary : scheme.primary,
          restingSide: filled || borderless
              ? BorderSide.none
              : BorderSide(color: border ?? scheme.outline),
        ),
      ),
    );
  }
}

/// Destructive controls retain a visible verb alongside their icon.
class DestructiveAction extends StatelessWidget {
  const DestructiveAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    ),
  );
}
