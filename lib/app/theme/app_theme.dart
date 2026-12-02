import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

final appTheme = ThemeData(
  fontFamily: 'Inter',
  colorScheme: const ColorScheme.light(
    primary: BrandColors.primary,
    secondary: BrandColors.accent,
    surface: Colors.white,
    onSurface: BrandColors.text,
    outline: BrandColors.border,
  ),
  scaffoldBackgroundColor: BrandColors.cream,
);
