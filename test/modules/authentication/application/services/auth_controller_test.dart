import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/authentication/application/services/auth_controller.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/auth_status.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';

import '../../../../helpers/fake_auth_repository.dart';

final session = AuthSession(
  id: 'session',
  user: const AuthUser(
    id: 'user',
    displayName: 'Octocat',
    login: 'octocat',
    providerId: 'github',
  ),
  createdAt: DateTime.utc(2026),
);

void main() {
  test(
    'restores once and handles started, expired, and closed events',
    () async {
      final repository = FakeAuthRepository();
      final controller = AuthController(repository);
      addTearDown(repository.events.close);
      addTearDown(controller.dispose);
      expect(controller.status, AuthStatus.unknown);
      await Future.wait([controller.restore(), controller.restore()]);
      expect(repository.restoreCount, 1);
      expect(controller.status, AuthStatus.unauthenticated);

      repository.events.add(SessionStarted(session));
      expect(controller.session, isNull);
      controller.authenticated(session);
      expect(controller.session, session);
      repository.events.add(const SessionExpired());
      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.expired, isTrue);
      repository.events.add(SessionStarted(session));
      repository.events.add(const SessionClosed());
      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.expired, isFalse);
    },
  );

  for (final signal in ['lagged', 'error', 'closed']) {
    test('reconciles after session stream $signal', () async {
      final repository = FakeAuthRepository()..session = session;
      final controller = AuthController(repository);
      addTearDown(repository.events.close);
      addTearDown(controller.dispose);
      await controller.restore();
      repository.session = null;
      switch (signal) {
        case 'lagged':
          repository.events.add(const SessionEventsLagged());
        case 'error':
          repository.events.addError(Exception('stream failed'));
        case 'closed':
          await repository.events.close();
      }
      await Future<void>.value();
      expect(repository.currentCount, 1);
      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.expired, isTrue);
      if (signal == 'lagged') {
        controller.authenticated(session);
        repository.events.add(const SessionClosed());
        expect(controller.status, AuthStatus.unauthenticated);
      }
    });
  }

  test('stream disturbances do not query Core while signed out', () async {
    final repository = FakeAuthRepository();
    final controller = AuthController(repository);
    addTearDown(controller.dispose);
    await controller.restore();
    repository.events.add(const SessionEventsLagged());
    repository.events.addError(Exception('stream failed'));
    await repository.events.close();
    await controller.refresh();
    expect(repository.currentCount, 0);
    expect(controller.status, AuthStatus.unauthenticated);
  });

  test('deduplicates sessions by id and handles refresh and logout', () async {
    final repository = FakeAuthRepository()..session = session;
    final controller = AuthController(repository);
    addTearDown(repository.events.close);
    addTearDown(controller.dispose);
    var changes = 0;
    controller.addListener(() => changes++);
    await controller.restore();
    repository.events.add(
      SessionStarted(
        AuthSession(
          id: session.id,
          user: session.user,
          createdAt: session.createdAt,
        ),
      ),
    );
    expect(changes, 1);
    repository.session = null;
    await controller.refresh();
    expect(controller.expired, isTrue);
    repository.session = session;
    controller.authenticated(session);
    await controller.logout();
    expect(controller.session, isNull);
    expect(controller.expired, isFalse);
  });

  test(
    'retries provider lookup and distinguishes malformed restore data',
    () async {
      final repository = FakeAuthRepository()
        ..session = session
        ..restoreFails = true
        ..providersFail = true;
      final controller = AuthController(repository);
      addTearDown(repository.events.close);
      addTearDown(controller.dispose);
      await expectLater(controller.restore(), throwsFormatException);
      expect(controller.status, AuthStatus.unknown);
      repository.restoreFails = false;
      await controller.restore();
      await expectLater(controller.providerName, throwsException);
      repository.providersFail = false;
      expect(await controller.providerName, 'GitHub');
    },
  );
}
