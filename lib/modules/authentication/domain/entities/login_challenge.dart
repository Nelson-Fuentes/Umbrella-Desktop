class LoginChallenge {
  const LoginChallenge({
    required this.attemptId,
    required this.expiresIn,
    required this.pollInterval,
    this.userCode,
    this.verificationUri,
  });

  final String attemptId;
  final Duration expiresIn;
  final Duration pollInterval;
  final String? userCode;
  final Uri? verificationUri;
}
