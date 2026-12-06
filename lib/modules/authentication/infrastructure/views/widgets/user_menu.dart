import '../../../../../shared/widgets/icon_action.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import 'user_avatar.dart';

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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No pudimos cerrar la sesión')),
        );
      }
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, left: 10, right: 6),
    child: Row(
      spacing: 10,
      children: [
        UserAvatar(
          displayName: widget.displayName,
          avatarUrl: widget.avatarUrl,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.displayName,
                overflow: TextOverflow.ellipsis,
                style: BrandTypography.providerButton.copyWith(
                  fontSize: 13,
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
                          style: BrandTypography.body.copyWith(
                            fontSize: 11,
                            color: context.brand.onSurfaceVariant,
                            height: 1.15,
                          ),
                        );
                },
              ),
            ],
          ),
        ),
        IconAction.custom(
          label: 'Cerrar sesión',
          compact: true,
          glyph: SvgPicture.string(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
            '<path d="m9 6 6 6-6 6" fill="none" stroke="#000" '
            'stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>'
            '</svg>',
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
              context.brand.onSurfaceVariant,
              BlendMode.srcIn,
            ),
            excludeFromSemantics: true,
          ),
          onPressed: _closing ? null : _logout,
        ),
      ],
    ),
  );
}
