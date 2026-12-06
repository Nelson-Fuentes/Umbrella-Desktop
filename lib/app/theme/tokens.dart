import 'package:material_ui/material_ui.dart';

abstract final class BrandColors {
  static const primary = Color(0xFF2B3A67);
  static const accent = Color(0xFFFF3B5C);
  static const cream = Color(0xFFF7F4EC);
  static const text = Color(0xFF1A1C23);
  static const border = Color(0xFFC9CCD6);
  static const mutedText = Color(0xFF6B6E7A);
  static const disabledText = Color(0xFFB9B3A0);
  static const workspaceCardBackground = Colors.white;
  static const workspaceCardBorder = border;
  static const workspaceSurface = Color(0xFFFBFAF6);
  static const workspaceDivider = Color(0xFFE4E1D6);
  static const workspaceHover = Color(0xFFF1EEE4);
  static const workspaceSelected = Color(0xFFECE8DB);
  static const projectText = Color(0xFF3F4250);
  static const primaryHover = Color(0xFF3D5AC0);
}

class ChatColors {
  const ChatColors({
    required this.shell,
    required this.background,
    required this.sidebar,
    required this.card,
    required this.soft,
    required this.line,
    required this.ink,
    required this.muted,
    required this.button,
    required this.warning,
    required this.selected,
    required this.logo,
  });

  final Color shell;
  final Color background;
  final Color sidebar;
  final Color card;
  final Color soft;
  final Color line;
  final Color ink;
  final Color muted;
  final Color button;
  final Color warning;
  final Color selected;
  final String logo;
  Color get accent => BrandColors.accent;
  Color get badge => BrandColors.primary;
  Color get white => Colors.white;
  Color get panelShadow => BrandColors.text.withValues(alpha: .16);
  Color get cardShadow => BrandColors.text.withValues(alpha: .12);
  Color get composerShadow => BrandColors.text.withValues(alpha: .10);
  Color get scrim => BrandColors.text.withValues(alpha: .50);
  Color get searchScrim => BrandColors.text.withValues(alpha: .45);

  static final light = ChatColors(
    shell: BrandColors.cream,
    background: Colors.white,
    sidebar: Colors.white,
    card: Colors.white,
    soft: BrandColors.cream,
    line: BrandColors.border,
    ink: BrandColors.text,
    muted: Color.lerp(BrandColors.text, BrandColors.mutedText, .85)!,
    button: BrandColors.primary,
    warning: Color.lerp(Colors.white, BrandColors.accent, .10)!,
    selected: Color.lerp(Colors.white, BrandColors.border, .40)!,
    logo: 'assets/brand/isotipo.svg',
  );

  static final dark = ChatColors(
    shell: BrandColors.text,
    background: Color.lerp(BrandColors.text, BrandColors.primary, .12)!,
    sidebar: Color.lerp(BrandColors.text, BrandColors.primary, .18)!,
    card: Color.lerp(BrandColors.text, BrandColors.primary, .32)!,
    soft: Color.lerp(BrandColors.text, BrandColors.primary, .50)!,
    line: BrandColors.border.withValues(alpha: .16),
    ink: BrandColors.cream,
    muted: BrandColors.disabledText,
    button: BrandColors.primaryHover,
    warning: Color.lerp(BrandColors.text, BrandColors.accent, .22)!,
    selected: BrandColors.primary,
    logo: 'assets/brand/isotipo-oscuro.svg',
  );
}

abstract final class WorkspaceLayout {
  static const inset = EdgeInsets.all(10);
  static const gap = 10.0;
  static const sectionGap = 18.0;
  static const paneRadius = BorderRadius.all(Radius.circular(16));
  static const modalRadius = BorderRadius.all(Radius.circular(22));
  static const actionRadius = BorderRadius.all(Radius.circular(12));
  static const mainPadding = EdgeInsets.symmetric(horizontal: 32, vertical: 28);
  static const heroPadding = EdgeInsets.symmetric(horizontal: 40, vertical: 34);
  static const listPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 16);
  static const maxWidth = 1020.0;
  static const loginWidth = 430.0;
  static const loginLockupGap = 30.0;
  static const loginContentGap = 20.0;
  static const loginPadding = EdgeInsets.symmetric(horizontal: 36, vertical: 40);
  static const loginProviderHeight = 48.0;
  static const actionHeight = 44.0;
  static final paneShadow = BoxShadow(
    color: BrandColors.text.withValues(alpha: .08),
    offset: const Offset(0, 18),
    blurRadius: 44,
  );
  static final modalShadow = BoxShadow(
    color: BrandColors.text.withValues(alpha: .10),
    offset: const Offset(0, 24),
    blurRadius: 60,
  );
}

abstract final class OverviewLayout {
  static const pagePadding = EdgeInsets.symmetric(horizontal: 32, vertical: 28);
  static const heroPadding = EdgeInsets.all(40);
  static const sectionPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 22);
  static const maxWidth = 1080.0;
  static const cardWidth = 260.0;
  static const cardGap = 16.0;
  static const sectionGap = 20.0;
  static const rowHeight = 44.0;
  static const heroRadius = 22.0;
  static const cardRadius = 18.0;
  static const titleSize = 38.0;
}

abstract final class DiagramLayout {
  static const inset = 12.0;
  static const nodeGap = 16.0;
  static const rankGap = 54.0;
  static const labelGap = 5.0;
  static const labelLane = 82.0;
  static const nodeWidth = 216.0;
  static const rootWidth = 360.0;
  static const nodeRadius = 10.0;
  static const viewportHeight = 460.0;
  static const zoomStep = 1.25;
  static const maxZoom = 5.0;
}

abstract final class ChatLayout {
  static const selectorWidth = 320.0;
  static const selectorRowPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 6,
  );
  static const selectorFieldHeight = 36.0;
  static const branchChipMaxWidth = 170.0;
  static const selectorMaxHeight = 470.0;
  static const searchWidth = 560.0;
  static const dialogWidth = 440.0;
  static const dialogPadding = EdgeInsets.all(24);
  static const searchInset = EdgeInsets.fromLTRB(16, 110, 16, 16);
  static const panelContentHeight = 460.0;
  static const progressWidth = 58.0;
  static const progressStroke = 5.0;
  static const usageBarHeight = 6.0;
  static const overlayRadius = BorderRadius.all(Radius.circular(14));
  static const overlayPadding = EdgeInsets.all(6);
  static const gap = 10.0;
  static const shellPadding = EdgeInsets.all(gap);
  static const sidebarWidth = 252.0;
  static const environmentWidth = 308.0;
  static const terminalWidth = 440.0;
  static const conversationMinWidth = 460.0;
  static const conversationWidth = 740.0;
  static const sidebarPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 10,
  );
  static const brandPadding = EdgeInsets.fromLTRB(10, 4, 6, 12);
  static const footerPadding = EdgeInsets.fromLTRB(10, 10, 10, 2);
  static const navPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 6);
  static const groupPadding = EdgeInsets.fromLTRB(10, 14, 10, 4);
  static const headerHeight = 52.0;
  static const headerPadding = EdgeInsets.only(left: 20, right: 12);
  static const transcriptPadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 28,
  );
  static const emptyPadding = EdgeInsets.fromLTRB(24, 24, 24, 42);
  static const promptPadding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 10,
  );
  static const promptWidthFactor = .78;
  static const composerInset = EdgeInsets.fromLTRB(24, 0, 24, 12);
  static const composerPadding = EdgeInsets.fromLTRB(10, 12, 10, 8);
  static const inputPadding = EdgeInsets.symmetric(horizontal: 6);
  static const captionPadding = EdgeInsets.fromLTRB(8, 7, 8, 0);
  static const chipPadding = EdgeInsets.symmetric(horizontal: 10);
  static const noticePadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 22,
  );
  static const buttonPadding = EdgeInsets.symmetric(horizontal: 16);
  static const cardInset = EdgeInsets.fromLTRB(12, 10, 12, 0);
  static const cardPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 15);
  static const panelRadius = BorderRadius.all(Radius.circular(16));
  static const cardRadius = BorderRadius.all(Radius.circular(14));
  static const noticeRadius = BorderRadius.all(Radius.circular(18));
  static const buttonRadius = BorderRadius.all(Radius.circular(10));
  static const controlRadius = BorderRadius.all(Radius.circular(8));
  static const badgeRadius = BorderRadius.all(Radius.circular(7));
  static const promptRadius = BorderRadius.only(
    topLeft: Radius.circular(16),
    topRight: Radius.circular(16),
    bottomLeft: Radius.circular(16),
    bottomRight: Radius.circular(4),
  );
  static const logoWidth = 22.0;
  static const logoHeight = 24.0;
  static const avatarSize = 28.0;
  static const badgeSize = 22.0;
  static const iconSize = 17.0;
  static const iconButtonSize = 32.0;
  static const navHeight = 34.0;
  static const chipHeight = 30.0;
  static const buttonHeight = 44.0;
  static const statusDot = 7.0;
  static const rowGap = 8.0;
  static const tightGap = 6.0;
  static const navGap = 1.0;
  static const exchangeGap = 24.0;
  static const lineWidth = 1.0;
  static const panelShadowOffset = Offset(0, 18);
  static const panelShadowBlur = 44.0;
  static const cardShadowOffset = Offset(0, 6);
  static const cardShadowBlur = 18.0;
  static const composerShadowOffset = Offset(0, 10);
  static const composerShadowBlur = 30.0;
}
