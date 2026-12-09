import 'package:material_ui/material_ui.dart';

abstract final class BrandColors {
  static const primary = Color(0xFF2B3A67);
  static const accent = Color(0xFFFF3B5C);
  static const canvas = Color(0xFFF4F5F9);
  static const text = Color(0xFF1A1C23);
  static const border = Color(0xFFD8DBE4);
  static const mutedText = Color(0xFF545867);
  static const disabledText = Color(0xFF9AA0AE);
  static const darkShell = Color(0xFF12141A);
  static const darkText = Color(0xFFF2F4F8);
  static const paper = Color(0xFFFFFFFF);
  static const danger = Color(0xFFA81F3A);
  static const darkDanger = Color(0xFFFF96A8);
  static const workspaceCardBackground = paper;
  static const workspaceCardBorder = border;
  static const workspaceSurface = paper;
  static const workspaceDivider = border;
  static const workspaceHover = Color(0xFFEEF0F6);
  static const workspaceSelected = Color(0xFFE4E8F7);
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
    required this.onButton,
    required this.success,
    required this.successBackground,
    required this.warningInk,
    required this.warning,
    required this.danger,
    required this.dangerBackground,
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
  final Color onButton;
  final Color success;
  final Color successBackground;
  final Color warningInk;
  final Color danger;
  final Color dangerBackground;
  Color get badge => BrandColors.primary;
  Color get white => BrandColors.paper;
  Color get panelShadow => BrandColors.text.withValues(alpha: .10);
  Color get cardShadow => BrandColors.text.withValues(alpha: .07);
  Color get composerShadow => BrandColors.text.withValues(alpha: .07);
  Color get scrim => BrandColors.text.withValues(alpha: .50);
  Color get searchScrim => BrandColors.text.withValues(alpha: .45);

  static const light = ChatColors(
    shell: BrandColors.canvas,
    background: BrandColors.canvas,
    sidebar: BrandColors.paper,
    card: BrandColors.paper,
    soft: BrandColors.workspaceHover,
    line: BrandColors.border,
    ink: BrandColors.text,
    muted: BrandColors.mutedText,
    button: BrandColors.primary,
    onButton: BrandColors.paper,
    success: Color(0xFF1F6B4A),
    successBackground: Color(0xFFE6F3EC),
    warningInk: Color(0xFF7A5200),
    warning: Color(0xFFFBF0D6),
    danger: BrandColors.danger,
    dangerBackground: Color(0xFFFBEAEE),
    selected: BrandColors.workspaceSelected,
    logo: 'assets/brand/isotipo.svg',
  );

  static const dark = ChatColors(
    shell: BrandColors.darkShell,
    background: BrandColors.darkShell,
    sidebar: Color(0xFF1A1D26),
    card: Color(0xFF1A1D26),
    soft: Color(0xFF232733),
    line: Color(0xFF303543),
    ink: BrandColors.darkText,
    muted: Color(0xFFADB2C1),
    button: Color(0xFFAFC0FF),
    onButton: BrandColors.darkShell,
    success: Color(0xFF7AD6AA),
    successBackground: Color(0xFF17301F),
    warningInk: Color(0xFFF0C463),
    warning: Color(0xFF352A10),
    danger: BrandColors.darkDanger,
    dangerBackground: Color(0xFF3A1B23),
    selected: Color(0xFF2A3354),
    logo: 'assets/brand/isotipo-oscuro.svg',
  );
}

abstract final class WorkspaceLayout {
  static const controlGap = 8.0;
  static const headerPadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 10,
  );
  static const noticeStripe = 4.0;
  static const progressHeight = 3.0;
  static const statusPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 3);
  static const dialogWidth = 560.0;
  static const dialogInset = EdgeInsets.symmetric(horizontal: 24, vertical: 20);
  static const responsiveActionsWidth = 340.0;
  static const inset = EdgeInsets.all(6);
  static const gap = 6.0;
  static const sectionGap = 14.0;
  static const paneRadius = BorderRadius.all(Radius.circular(18));
  static const modalRadius = cardRadius;
  static const actionRadius = BorderRadius.all(Radius.circular(8));
  static const cardRadius = BorderRadius.all(Radius.circular(12));
  static const cardPadding = EdgeInsets.all(16);
  static const pagePadding = EdgeInsets.all(24);
  static const pageHeaderHeight = 60.0;
  static const rowMinHeight = 44.0;
  static const projectRowMinHeight = 56.0;
  static const projectRowTextGap = 2.0;
  static const statusRadius = BorderRadius.all(Radius.circular(99));
  static const focusWidth = 2.0;
  static const actionPadding = EdgeInsets.symmetric(horizontal: 14);
  static const compactActionHeight = 30.0;
  static const mainPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 18);
  static const heroPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 18);
  static const listPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 7);
  static const maxWidth = 1040.0;
  static const loginWidth = 430.0;
  static const loginLockupGap = 22.0;
  static const loginContentGap = 14.0;
  static const loginPadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 24,
  );
  static const actionHeight = 36.0;
  static final paneShadow = BoxShadow(
    color: BrandColors.text.withValues(alpha: .10),
    offset: const Offset(0, 18),
    blurRadius: 44,
  );
  static final cardShadow = BoxShadow(
    color: BrandColors.text.withValues(alpha: .07),
    offset: const Offset(0, 6),
    blurRadius: 18,
  );
  static final modalShadow = BoxShadow(
    color: BrandColors.text.withValues(alpha: .10),
    offset: const Offset(0, 18),
    blurRadius: 44,
  );
}

abstract final class OverviewLayout {
  static const cardWidth = 280.0;
  static const cardGap = 16.0;
  static const usageWarning = 70.0;
  static const usageCritical = 90.0;
}

abstract final class ProjectConfigLayout {
  static const tabWidth = 56.0;
  static const setupWidth = 760.0;
  static const setupHeight = 520.0;
  static const repositoryPickerHeight = 340.0;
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
  static const selectorWidth = 264.0;
  static const selectorSubmenuWidth = 256.0;
  static const selectorRowPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 6,
  );
  static const selectorFieldHeight = 36.0;
  static const branchChipMaxWidth = 170.0;
  static const selectorMaxHeight = 470.0;
  static const menuElevation = 6.0;
  static const attachmentsMaxHeight = 112.0;
  static const searchWidth = 560.0;
  static const dialogWidth = 440.0;
  static const dialogPadding = EdgeInsets.all(24);
  static const searchInset = EdgeInsets.fromLTRB(16, 110, 16, 16);
  static const panelContentHeight = 460.0;
  static const overlayRadius = BorderRadius.all(Radius.circular(14));
  static const overlayPadding = EdgeInsets.all(6);
  static const gap = 6.0;
  static const shellPadding = EdgeInsets.all(gap);
  static const sidebarWidth = 248.0;
  static const environmentWidth = 308.0;
  static const environmentMinWidth = 240.0;
  static const environmentMaxWidth = 560.0;
  static const panelResizeExtent = 12.0;
  static const panelResizeStep = 16.0;
  static const panelGripHeight = 32.0;
  static const panelGripWidth = 2.0;
  static const noticeHeightFactor = .25;
  static const usageProgressHeight = 6.0;
  static const terminalWidth = 440.0;
  static const conversationMinWidth = 460.0;
  static const conversationWidth = 760.0;
  static const sidebarPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 14,
  );
  static const brandPadding = EdgeInsets.fromLTRB(8, 0, 0, 10);
  static const footerPadding = EdgeInsets.fromLTRB(8, 12, 0, 0);
  static const navVerticalPadding = 6.0;
  static const navPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: navVerticalPadding,
  );
  static const groupPadding = EdgeInsets.fromLTRB(10, 12, 10, 2);
  static const headerHeight = 44.0;
  static const headerPadding = EdgeInsets.only(left: 14, right: 8);
  static const transcriptPadding = EdgeInsets.symmetric(
    horizontal: 22,
    vertical: 18,
  );
  static const emptyPadding = EdgeInsets.fromLTRB(22, 18, 22, 32);
  static const promptPadding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 8,
  );
  static const promptWidthFactor = .78;
  static const composerInset = EdgeInsets.fromLTRB(22, 0, 22, 10);
  static const composerPadding = EdgeInsets.fromLTRB(10, 12, 10, 8);
  static const inputPadding = EdgeInsets.symmetric(horizontal: 6);
  static const captionPadding = EdgeInsets.fromLTRB(8, 7, 8, 0);
  static const chipPadding = EdgeInsets.symmetric(horizontal: 10);
  static const noticePadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 22,
  );
  static const buttonPadding = EdgeInsets.symmetric(horizontal: 16);
  static const cardInset = EdgeInsets.fromLTRB(10, 6, 10, 0);
  static const cardPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 7);
  static const panelRadius = BorderRadius.all(Radius.circular(18));
  static const cardRadius = WorkspaceLayout.cardRadius;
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
  static const logoWidth = 26.0;
  static const logoHeight = 28.0;
  static const avatarSize = 32.0;
  static const badgeSize = 22.0;
  static const iconSize = 18.0;
  static const iconButtonSize = 30.0;
  static const navHeight = 36.0;
  static const chipHeight = 28.0;
  static const buttonHeight = 36.0;
  static const statusDot = 7.0;
  static const rowGap = 8.0;
  static const tightGap = 6.0;
  static const navGap = 4.0;
  static const navContentGap = 10.0;
  static const sessionActionGap = 2.0;
  static const newSessionPadding = EdgeInsets.symmetric(vertical: 8);
  static const exchangeGap = 24.0;
  static const lineWidth = 1.0;
  static const panelShadowOffset = Offset(0, 18);
  static const panelShadowBlur = 44.0;
  static const cardShadowOffset = Offset(0, 6);
  static const cardShadowBlur = 18.0;
  static const composerShadowOffset = Offset(0, 10);
  static const composerShadowBlur = 30.0;
}

extension BrandThemeContext on BuildContext {
  ColorScheme get brand => Theme.of(this).colorScheme;
  ChatColors get palette =>
      brand.brightness == Brightness.dark ? ChatColors.dark : ChatColors.light;
}
