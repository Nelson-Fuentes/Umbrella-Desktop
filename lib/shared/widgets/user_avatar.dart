import 'package:material_ui/material_ui.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({required this.displayName, this.avatarUrl, super.key});

  final String displayName;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final initials = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final url = avatarUrl;
    return CircleAvatar(
      foregroundImage: url == null ? null : NetworkImage(url),
      onForegroundImageError: url == null ? null : (_, _) {},
      child: Text(initials),
    );
  }
}
