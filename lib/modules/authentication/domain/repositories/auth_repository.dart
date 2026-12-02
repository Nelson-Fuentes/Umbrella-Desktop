import '../entities/auth_session.dart';
import '../entities/identity_provider.dart';
import '../entities/login_challenge.dart';
import '../enums/login_failure.dart';

abstract interface class AuthRepository {
  Future<List<IdentityProvider>> listProviders();
  Future<AuthSession?> restoreSession();
  Future<LoginChallenge> beginLogin(String providerId);
  Future<LoginOutcome> pollLogin(String attemptId);
  Future<void> cancelLogin(String attemptId);
  Future<AuthSession?> currentSession();
  Future<void> logout();
  Stream<SessionEvent> sessionEvents();
}

sealed class LoginOutcome {
  const LoginOutcome();
}

final class LoginPending extends LoginOutcome {
  const LoginPending(this.nextPollIn);
  final Duration nextPollIn;
}

final class LoginAuthenticated extends LoginOutcome {
  const LoginAuthenticated(this.session);
  final AuthSession session;
}

final class LoginFailed extends LoginOutcome {
  const LoginFailed(this.reason);
  final LoginFailure reason;
}

sealed class SessionEvent {
  const SessionEvent();
}

final class SessionStarted extends SessionEvent {
  const SessionStarted(this.session);
  final AuthSession session;
}

final class SessionExpired extends SessionEvent {
  const SessionExpired();
}

final class SessionClosed extends SessionEvent {
  const SessionClosed();
}

final class SessionEventsLagged extends SessionEvent {
  const SessionEventsLagged();
}
