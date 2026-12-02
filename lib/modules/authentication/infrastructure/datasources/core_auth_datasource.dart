import '../../../../src/rust/api/authentication.dart' as wire;

class CoreAuthDatasource {
  const CoreAuthDatasource();

  Future<List<wire.ProviderView>> listProviders() => wire.listProviders();
  Future<wire.SessionView?> restoreSession() => wire.restoreSession();
  Future<wire.SessionView?> currentSession() => wire.currentSession();
  Future<void> logout() => wire.logout();
  Future<wire.LoginChallengeView> beginLogin(String providerId) =>
      wire.beginLogin(providerId: providerId);
  Future<wire.PollOutcomeView> pollLogin(String attemptId) =>
      wire.pollLogin(attemptId: attemptId);
  Future<void> cancelLogin(String attemptId) =>
      wire.cancelLogin(attemptId: attemptId);
  Stream<wire.SessionEventView> sessionEvents() => wire.sessionEvents();
}
