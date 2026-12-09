import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/user_avatar.dart';

class UserMenu extends StatefulWidget {
  const UserMenu({
    super.key,
    required this.displayName,
    required this.providerName,
    required this.onLogout,
    this.avatarUrl,
  });

  final String displayName;
  final Future<String?> providerName;
  final Uri? avatarUrl;
  final Future<void> Function() onLogout;

  @override
  State<UserMenu> createState() => _UserMenuState();
}

class _UserMenuState extends State<UserMenu> {
  bool _closing = false;

  Future<void> _logout() async {
    setState(() => _closing = true);
    try {
      await widget.onLogout();
    } on Exception {
      if (mounted) {
        Notice.show(context, title: 'No pudimos cerrar la sesión');
      }
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: ChatLayout.footerPadding,
    child: Row(
      spacing: ChatLayout.navContentGap,
      children: [
        UserAvatar(
          displayName: widget.displayName,
          avatarUrl: widget.avatarUrl?.toString(),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.displayName,
                overflow: TextOverflow.ellipsis,
                style: ChatTypography.emphasized.copyWith(
                  color: context.brand.onSurface,
                  height: 1.15,
                ),
              ),
              FutureBuilder<String?>(
                future: widget.providerName,
                builder: (context, snapshot) {
                  final provider = snapshot.data;
                  return provider == null
                      ? const SizedBox.shrink()
                      : Text(
                          'vía $provider',
                          overflow: TextOverflow.ellipsis,
                          style: BrandTypography.caption.copyWith(
                            color: context.brand.onSurfaceVariant,
                            height: 1.15,
                          ),
                        );
                },
              ),
            ],
          ),
        ),
        PopupMenuButton<VoidCallback>(
          tooltip: 'Menú de usuario',
          enabled: !_closing,
          icon: const Icon(Icons.more_horiz),
          style: visibleButtonFocus(
            IconButton.styleFrom(
              fixedSize: const Size.square(WorkspaceLayout.actionHeight),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const RoundedRectangleBorder(
                borderRadius: WorkspaceLayout.actionRadius,
              ),
            ),
            context.brand.primary,
            restingSide: BorderSide(color: context.brand.outline),
          ),
          onSelected: (action) => action(),
          itemBuilder: (_) => [
            PopupMenuItem(value: _logout, child: const Text('Cerrar sesión')),
          ],
        ),
      ],
    ),
  );
}
