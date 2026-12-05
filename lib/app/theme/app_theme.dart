import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

const _workspaceButtonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(10)),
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
  tooltipTheme: const TooltipThemeData(
    decoration: BoxDecoration(
      color: BrandColors.text,
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    textStyle: TextStyle(color: Colors.white),
  ),
  scaffoldBackgroundColor: BrandColors.cream,
);
