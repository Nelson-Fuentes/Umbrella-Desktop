import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

const _workspaceButtonShape = RoundedRectangleBorder(
  borderRadius: WorkspaceLayout.actionRadius,
);

final appTheme = ThemeData(
  fontFamily: 'Inter',
  colorScheme: const ColorScheme.light(
    primary: BrandColors.primary,
    secondary: BrandColors.accent,
    surface: Colors.white,
    onSurface: BrandColors.text,
    outline: BrandColors.border,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: _workspaceButtonShape,
      textStyle: BrandTypography.workspaceLabel(14, weight: 600),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      shape: _workspaceButtonShape,
      side: const BorderSide(color: BrandColors.workspaceCardBorder),
      textStyle: BrandTypography.workspaceLabel(14, weight: 600),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      shape: _workspaceButtonShape,
      textStyle: BrandTypography.workspaceLabel(14, weight: 600),
    ),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: WorkspaceLayout.modalRadius,
      side: BorderSide(color: BrandColors.border),
    ),
  ),
  tooltipTheme: const TooltipThemeData(
    decoration: BoxDecoration(
      color: BrandColors.text,
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    textStyle: TextStyle(color: Colors.white),
  ),
  scaffoldBackgroundColor: BrandColors.cream,
);

ThemeData chatTheme({required bool dark}) {
  final colors = dark ? ChatColors.dark : ChatColors.light;
  return ThemeData(
    fontFamily: 'Inter',
    colorScheme: ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: colors.button,
      onPrimary: Colors.white,
      secondary: BrandColors.accent,
      onSecondary: BrandColors.text,
      error: BrandColors.accent,
      onError: BrandColors.text,
      surface: colors.background,
      onSurface: colors.ink,
      outline: colors.line,
      onSurfaceVariant: colors.muted,
    ),
    scaffoldBackgroundColor: colors.shell,
    dividerColor: colors.line,
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.button,
      linearTrackColor: colors.selected,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.ink,
      selectionColor: colors.selected,
      selectionHandleColor: colors.button,
    ),
    tooltipTheme: appTheme.tooltipTheme,
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.ink,
        shape: const RoundedRectangleBorder(
          borderRadius: ChatLayout.buttonRadius,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, ChatLayout.buttonHeight),
        padding: ChatLayout.buttonPadding,
        shape: const RoundedRectangleBorder(
          borderRadius: ChatLayout.buttonRadius,
        ),
        textStyle: ChatTypography.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.ink,
        backgroundColor: Colors.transparent,
        minimumSize: const Size(0, ChatLayout.buttonHeight),
        padding: ChatLayout.buttonPadding,
        side: BorderSide(color: colors.muted),
        shape: const RoundedRectangleBorder(
          borderRadius: ChatLayout.buttonRadius,
        ),
        textStyle: ChatTypography.button,
      ),
    ),
  );
}
