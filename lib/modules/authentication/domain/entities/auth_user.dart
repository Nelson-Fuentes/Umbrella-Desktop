class AuthUser {
  const AuthUser({
    required this.id,
    required this.displayName,
    required this.login,
    required this.providerId,
    this.avatarUrl,
    this.verifiedEmail,
  });

  final String id;
  final String displayName;
  final String login;
  final String providerId;
  final Uri? avatarUrl;
  final String? verifiedEmail;
}
