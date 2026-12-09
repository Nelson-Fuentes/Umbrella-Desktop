import '../../domain/entities/login_challenge.dart';
import '../../domain/repositories/auth_repository.dart';
import '../ports/url_launcher_port.dart';

class StartLogin {
  const StartLogin(this._repository, this._launcher);

  final AuthRepository _repository;
  final UrlLauncherPort _launcher;

  Future<({LoginChallenge challenge, bool browserFailed, DateTime expiresAt})>
  call(String providerId) async {
    final challenge = await _repository.beginLogin(providerId);
    final expiresAt = DateTime.now().add(challenge.expiresIn);
    final browserFailed =
        challenge.verificationUri != null &&
        !await openVerificationUri(challenge);
    return (
      challenge: challenge,
      browserFailed: browserFailed,
      expiresAt: expiresAt,
    );
  }

  Future<bool> openVerificationUri(LoginChallenge challenge) async {
    final uri = challenge.verificationUri;
    if (uri == null) return false;
    try {
      return await _launcher.open(uri);
    } on Exception {
      return false;
    }
  }
}
