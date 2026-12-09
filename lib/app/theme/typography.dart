import 'package:material_ui/material_ui.dart';

abstract final class BrandTypography {
  static const monospace = 'Liberation Mono';
  // The bundled families are variable fonts. Select wght explicitly rather
  // than relying on weight matching against multiple copies of the same file.
  static const lockup = TextStyle(
    textBaseline: TextBaseline.alphabetic,
    fontFamily: 'Outfit',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
  );
  static const loginTitle = TextStyle(
    textBaseline: TextBaseline.alphabetic,
    fontFamily: 'Outfit',
    fontSize: 30,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );
  static const body = TextStyle(
    textBaseline: TextBaseline.alphabetic,
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
    height: 1.5,
  );
  static final caption = body.copyWith(fontSize: 13);
  static const code = TextStyle(fontFamily: monospace, fontSize: 12.5);
  static const chip = TextStyle(
    textBaseline: TextBaseline.alphabetic,
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
    letterSpacing: 0,
    height: kTextHeightNone,
  );
  static final workspaceTitle = loginTitle.copyWith(fontSize: 26);

  static final sectionTitle = loginTitle.copyWith(fontSize: 16);

  static TextStyle workspaceLabel(
    double size, {
    int weight = 400,
    Color? color,
  }) => body.copyWith(
    fontSize: size,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    fontVariations: [FontVariation('wght', weight.toDouble())],
    height: kTextHeightNone,
    color: color,
  );
}

abstract final class ChatTypography {
  static final transcript = BrandTypography.body.copyWith(height: 1.65);
  static final input = BrandTypography.body;
  static final caption = BrandTypography.workspaceLabel(11);
  static final chip = BrandTypography.workspaceLabel(11, weight: 500);
  static final navigation = BrandTypography.workspaceLabel(14);
  static final emphasized = BrandTypography.workspaceLabel(14, weight: 600);
  static final header = BrandTypography.workspaceLabel(13, weight: 600);
  static final button = BrandTypography.workspaceLabel(13, weight: 600);
  static final section = BrandTypography.workspaceLabel(12, weight: 600);
  static final shortcut = BrandTypography.workspaceLabel(12);
  static final wordmark = BrandTypography.lockup.copyWith(fontSize: 17);
  static final emptyTitle = BrandTypography.workspaceTitle;
  static final noticeTitle = BrandTypography.loginTitle.copyWith(fontSize: 16);
  static final dialogTitle = BrandTypography.loginTitle.copyWith(fontSize: 18);
  static final percentage = BrandTypography.loginTitle.copyWith(fontSize: 20);
  static final noticeBody = BrandTypography.body.copyWith(height: 1.55);
  static final badge = BrandTypography.lockup.copyWith(fontSize: 11);
  static final avatar = BrandTypography.workspaceLabel(12, weight: 700);
}
