import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

const _buttonShape = RoundedRectangleBorder(
  borderRadius: WorkspaceLayout.actionRadius,
);

final appTheme = chatTheme(dark: false);
final darkAppTheme = chatTheme(dark: true);

ThemeData chatTheme({required bool dark}) {
  final colors = dark ? ChatColors.dark : ChatColors.light;
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: colors.button,
    onPrimary: dark ? BrandColors.darkShell : BrandColors.paper,
    secondary: dark ? colors.button : BrandColors.primaryHover,
    onSecondary: dark ? BrandColors.darkShell : BrandColors.paper,
    primaryContainer: colors.selected,
    onPrimaryContainer: colors.ink,
    error: dark ? BrandColors.darkDanger : BrandColors.danger,
    onError: dark ? BrandColors.darkShell : BrandColors.paper,
    errorContainer: colors.warning,
    onErrorContainer: colors.ink,
    surface: colors.background,
    surfaceContainerLow: colors.card,
    surfaceContainerHighest: colors.soft,
    onSurface: colors.ink,
    onSurfaceVariant: colors.muted,
    outline: colors.line,
    outlineVariant: colors.line,
    scrim: BrandColors.text,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Inter');
  final body = BrandTypography.body.copyWith(color: colors.ink);
  final page = BrandTypography.workspaceTitle.copyWith(color: colors.ink);
  final title = BrandTypography.sectionTitle.copyWith(color: colors.ink);
  final button = ChatTypography.button;
  final dialogShape = RoundedRectangleBorder(
    borderRadius: WorkspaceLayout.modalRadius,
    side: BorderSide(color: colors.line),
  );

  return base.copyWith(
    scaffoldBackgroundColor: colors.shell,
    dividerColor: colors.line,
    textTheme: base.textTheme.copyWith(
      bodyLarge: body,
      bodyMedium: body,
      bodySmall: BrandTypography.caption.copyWith(color: colors.muted),
      headlineLarge: page,
      headlineMedium: page,
      titleLarge: title,
      titleMedium: title,
      labelLarge: button,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, WorkspaceLayout.actionHeight),
        shape: _buttonShape,
        textStyle: button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, WorkspaceLayout.actionHeight),
        shape: _buttonShape,
        side: BorderSide(color: colors.line),
        textStyle: button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: _buttonShape, textStyle: button),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: title,
      contentTextStyle: body,
      shape: dialogShape,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: colors.ink,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      textStyle: BrandTypography.caption.copyWith(color: colors.background),
    ),
    cardTheme: CardThemeData(
      color: colors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: ChatLayout.cardRadius,
        side: BorderSide(color: colors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      contentPadding: WorkspaceLayout.listPadding,
      border: OutlineInputBorder(
        borderRadius: WorkspaceLayout.actionRadius,
        borderSide: BorderSide(color: colors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: WorkspaceLayout.actionRadius,
        borderSide: BorderSide(color: colors.line),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.button,
      linearTrackColor: colors.selected,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.ink,
      selectionColor: colors.selected,
      selectionHandleColor: colors.button,
    ),
  );
}
