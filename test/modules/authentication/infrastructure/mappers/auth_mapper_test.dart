import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/login_failure.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/mappers/auth_mapper.dart';
import 'package:umbrella_desktop/src/rust/api/authentication.dart' as wire;

const session = wire.SessionView(
  sessionId: 'session',
  user: wire.UserView(
    id: 'user',
    displayName: 'Octocat',
    login: 'octocat',
    providerId: 'github',
  ),
  createdAt: '2026-12-02T12:00:00Z',
);

void main() {
  test('maps providers, challenge timings, and nullable profile fields', () {
    final provider = AuthMapper.provider(
      const wire.ProviderView(id: 'github', displayName: 'GitHub'),
    );
    expect(provider.id, 'github');
    expect(provider.displayName, 'GitHub');
    final challenge = AuthMapper.challenge(
      const wire.LoginChallengeView(
        attemptId: 'attempt',
        kind: 'device_code',
        userCode: 'TEST-CODE',
        verificationUri: 'https://github.com/login/device',
        expiresInSecs: 300,
        pollIntervalSecs: 5,
      ),
    );
    expect(challenge.userCode, 'TEST-CODE');
    expect(
      challenge.verificationUri.toString(),
      'https://github.com/login/device',
    );
    expect(challenge.expiresIn.inSeconds, 300);
    expect(challenge.pollInterval.inSeconds, 5);
    final mapped = AuthMapper.session(session);
    expect(mapped.user.login, 'octocat');
    expect(mapped.user.avatarUrl, isNull);
    expect(mapped.user.verifiedEmail, isNull);
    expect(mapped.createdAt, DateTime.utc(2026, 12, 2, 12));
  });

  test('maps all outcomes and session events', () {
    final pending =
        AuthMapper.outcome(
              const wire.PollOutcomeView(kind: 'pending', nextPollInSecs: 10),
            )
            as LoginPending;
    expect(pending.nextPollIn.inSeconds, 10);
    final authenticated =
        AuthMapper.outcome(
              const wire.PollOutcomeView(
                kind: 'authenticated',
                session: session,
              ),
            )
            as LoginAuthenticated;
    expect(authenticated.session.id, 'session');
    for (final (reason, expected) in [
      ('denied', LoginFailure.denied),
      ('expired', LoginFailure.expired),
      ('provider_unavailable', LoginFailure.providerUnavailable),
      ('secure_storage_unavailable', LoginFailure.secureStorageUnavailable),
    ]) {
      final failed =
          AuthMapper.outcome(
                wire.PollOutcomeView(kind: 'failed', reason: reason),
              )
              as LoginFailed;
      expect(failed.reason, expected);
    }
    expect(
      AuthMapper.event(
        const wire.SessionEventView(kind: 'started', session: session),
      ),
      isA<SessionStarted>(),
    );
    expect(
      AuthMapper.event(const wire.SessionEventView(kind: 'expired')),
      isA<SessionExpired>(),
    );
    expect(
      AuthMapper.event(const wire.SessionEventView(kind: 'closed')),
      isA<SessionClosed>(),
    );
    expect(
      AuthMapper.event(const wire.SessionEventView(kind: 'lagged')),
      isA<SessionEventsLagged>(),
    );
    expect(
      () =>
          AuthMapper.outcome(const wire.PollOutcomeView(kind: 'authenticated')),
      throwsFormatException,
    );
  });
}
