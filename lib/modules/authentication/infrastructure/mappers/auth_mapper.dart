import '../../../../src/rust/api/authentication.dart' as wire;
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/entities/identity_provider.dart';
import '../../domain/entities/login_challenge.dart';
import '../../domain/enums/login_failure.dart';
import '../../domain/enums/provider_status.dart';
import '../../domain/repositories/auth_repository.dart';

abstract final class AuthMapper {
  static IdentityProvider provider(wire.ProviderView view) => IdentityProvider(
    view.id,
    view.displayName,
    switch (view.status) {
      'enabled' => ProviderStatus.enabled,
      'coming_soon' => ProviderStatus.comingSoon,
      _ => throw FormatException('Estado de proveedor desconocido', view.status),
    },
  );

  static LoginChallenge challenge(wire.LoginChallengeView view) =>
      LoginChallenge(
        attemptId: view.attemptId,
        expiresIn: Duration(seconds: view.expiresInSecs),
        pollInterval: Duration(seconds: view.pollIntervalSecs),
        userCode: view.userCode,
        verificationUri: _uri(view.verificationUri),
      );

  static AuthSession session(wire.SessionView view) => AuthSession(
    id: view.sessionId,
    user: AuthUser(
      id: view.user.id,
      displayName: view.user.displayName,
      login: view.user.login,
      providerId: view.user.providerId,
      avatarUrl: _uri(view.user.avatarUrl),
      verifiedEmail: view.user.verifiedEmail,
    ),
    createdAt: DateTime.parse(view.createdAt),
  );

  static LoginOutcome outcome(wire.PollOutcomeView view) =>
      switch ((view.kind, view.nextPollInSecs, view.session, view.reason)) {
        ('pending', final int seconds, null, null) when seconds > 0 =>
          LoginPending(Duration(seconds: seconds)),
        ('authenticated', null, final wire.SessionView value, null) =>
          LoginAuthenticated(session(value)),
        ('failed', null, null, final String reason) => LoginFailed(
          switch (reason) {
            'denied' => LoginFailure.denied,
            'expired' => LoginFailure.expired,
            'provider_unavailable' => LoginFailure.providerUnavailable,
            'secure_storage_unavailable' => LoginFailure.secureStorageUnavailable,
            _ => throw FormatException('Motivo de fallo desconocido', reason),
          },
        ),
        _ => throw FormatException('Resultado de login inválido', view.kind),
      };

  static SessionEvent event(wire.SessionEventView view) =>
      switch ((view.kind, view.session)) {
        ('started', final wire.SessionView value) => SessionStarted(session(value)),
        ('expired', null) => const SessionExpired(),
        ('closed', null) => const SessionClosed(),
        ('lagged', null) => const SessionEventsLagged(),
        _ => throw FormatException('Evento de sesión inválido', view.kind),
      };

  static Uri? _uri(String? value) => value == null ? null : Uri.parse(value);
}
