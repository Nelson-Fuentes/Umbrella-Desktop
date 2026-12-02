import 'auth_user.dart';

class AuthSession {
  const AuthSession({
    required this.id,
    required this.user,
    required this.createdAt,
  });

  final String id;
  final AuthUser user;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) => other is AuthSession && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
