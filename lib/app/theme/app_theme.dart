import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

const _buttonShape = RoundedRectangleBorder(
  borderRadius: WorkspaceLayout.actionRadius,
);

ButtonStyle visibleButtonFocus(
  ButtonStyle style,
  Color color, {
  BorderSide? restingSide,
}) => style.copyWith(
  side: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused)
        ? BorderSide(color: color, width: WorkspaceLayout.focusWidth)
        : restingSide ?? style.side?.resolve(states),
  ),
);

final appTheme = chatTheme(dark: false);
final darkAppTheme = chatTheme(dark: true);

ThemeData chatTheme({required bool dark}) {
  final colors = dark ? ChatColors.dark : ChatColors.light;
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: colors.button,
    onPrimary: colors.onButton,
    secondary: colors.button,
    onSecondary: colors.onButton,
    primaryContainer: colors.selected,
    onPrimaryContainer: colors.ink,
    error: colors.danger,
    onError: colors.onButton,
    errorContainer: colors.dangerBackground,
    onErrorContainer: colors.danger,
    surface: colors.card,
    surfaceContainerLow: colors.card,
    surfaceContainerHighest: colors.soft,
    onSurface: colors.ink,
    onSurfaceVariant: colors.muted,
    outline: colors.line,
    outlineVariant: colors.line,
    scrim: BrandColors.text,
  );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Inter',
    focusColor: colors.button.withValues(alpha: .28),
  );
  final body = BrandTypography.body.copyWith(color: colors.ink);
  final page = BrandTypography.workspaceTitle.copyWith(color: colors.ink);
  final title = BrandTypography.sectionTitle.copyWith(color: colors.ink);
  final button = ChatTypography.button;
  final dialogShape = RoundedRectangleBorder(
    borderRadius: WorkspaceLayout.modalRadius,
    side: BorderSide(color: colors.line),
  );
  OutlineInputBorder fieldBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: WorkspaceLayout.actionRadius,
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    visualDensity: VisualDensity.standard,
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
      labelMedium: BrandTypography.chip.copyWith(color: colors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: visibleButtonFocus(
        FilledButton.styleFrom(
          minimumSize: const Size(0, WorkspaceLayout.actionHeight),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: WorkspaceLayout.actionPadding,
          shape: _buttonShape,
          textStyle: button,
        ),
        colors.onButton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: visibleButtonFocus(
        OutlinedButton.styleFrom(
          minimumSize: const Size(0, WorkspaceLayout.actionHeight),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: WorkspaceLayout.actionPadding,
          shape: _buttonShape,
          foregroundColor: colors.ink,
          backgroundColor: colors.card,
          textStyle: button,
        ),
        colors.button,
        restingSide: BorderSide(color: colors.line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: visibleButtonFocus(
        TextButton.styleFrom(
          minimumSize: const Size(0, WorkspaceLayout.actionHeight),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: WorkspaceLayout.actionPadding,
          shape: _buttonShape,
          textStyle: button,
        ),
        colors.button,
      ),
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
        borderRadius: WorkspaceLayout.actionRadius,
      ),
      textStyle: BrandTypography.caption.copyWith(color: colors.background),
    ),
    cardTheme: CardThemeData(
      color: colors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: WorkspaceLayout.cardRadius,
        side: BorderSide(color: colors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      filled: true,
      fillColor: colors.card,
      hintStyle: BrandTypography.caption.copyWith(color: colors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      constraints: const BoxConstraints(minHeight: 40),
      floatingLabelStyle: BrandTypography.caption.copyWith(color: colors.ink),
      border: fieldBorder(colors.muted),
      enabledBorder: fieldBorder(colors.muted),
      disabledBorder: fieldBorder(colors.line),
      errorBorder: fieldBorder(colors.danger),
      focusedBorder: fieldBorder(
        colors.button,
        width: WorkspaceLayout.focusWidth,
      ),
      focusedErrorBorder: fieldBorder(
        colors.danger,
        width: WorkspaceLayout.focusWidth,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.button,
      linearTrackColor: colors.selected,
      circularTrackColor: colors.selected,
      borderRadius: WorkspaceLayout.statusRadius,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.ink,
      selectionColor: colors.selected,
      selectionHandleColor: colors.button,
    ),
  );
}
