import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.displayName, this.avatarUrl});

  final String displayName;
  final Uri? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final name = displayName.trim();
    final fallback = Center(
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: BrandTypography.lockup.copyWith(
          fontSize: 12,
          color: context.brand.surface,
        ),
      ),
    );
    return ClipOval(
      child: ColoredBox(
        color: context.brand.error,
        child: SizedBox(
          width: 26,
          height: 26,
          child: avatarUrl == null
              ? fallback
              : Image.network(
                  avatarUrl.toString(),
                  fit: BoxFit.cover,
                  frameBuilder: (_, child, frame, sync) =>
                      sync || frame != null ? child : fallback,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}
