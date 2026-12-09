import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/authentication/application/ports/url_launcher_port.dart';
import 'package:umbrella_desktop/modules/authentication/application/services/auth_controller.dart';
import 'package:umbrella_desktop/modules/authentication/application/services/login_controller.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/login_failure.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';

import '../../../../helpers/fake_auth_repository.dart';

class RecordingLauncher implements UrlLauncherPort {
  final opened = <Uri>[];
  bool succeeds = true;

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return succeeds;
  }
}

class _OfflineRepository extends FakeAuthRepository {
  @override
  Future<LoginOutcome> pollLogin(String attemptId) async {
    pollCount++;
    throw const SocketException('offline');
  }
}

void main() {
  testWidgets('acota reintentos de red y cancela el intento al disponer', (
    tester,
  ) async {
    final repository = _OfflineRepository();
    final login = LoginController(
      repository,
      RecordingLauncher(),
      (_) => fail('Unexpected login'),
    );
    addTearDown(repository.events.close);
    await login.start('github');
    await tester.pump();

    await tester.pump(const Duration(seconds: 1));
    expect(repository.pollCount, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(repository.pollCount, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(repository.pollCount, 2);
    await tester.pump(const Duration(seconds: 4));
    expect(repository.pollCount, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(repository.pollCount, 3);

    login.dispose();
    await tester.pump(const Duration(seconds: 30));
    expect(repository.cancelCount, 1);
    expect(repository.pollCount, 3);
  });

  testWidgets('opens the device URI, reports a failure and resets on retry', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final launcher = RecordingLauncher()..succeeds = false;
    repository.outcomes.add(const LoginFailed(LoginFailure.expired));
    final controller = LoginController(
      repository,
      launcher,
      (_) => fail('Unexpected login'),
    );
    addTearDown(repository.events.close);
    addTearDown(controller.dispose);
    await controller.start('github');
    expect(controller.challenge?.userCode, 'TEST-CODE');
    expect(launcher.opened, [controller.challenge?.verificationUri]);
    expect(controller.browserFailed, isTrue);
    launcher.succeeds = true;
    await controller.openVerificationUri();
    expect(controller.browserFailed, isFalse);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(controller.challenge, isNull);
    expect(controller.failure, LoginFailure.expired);
    controller.retry();
    expect(controller.failure, isNull);
  });

  testWidgets('cancel wins over a successful poll already in flight', (
    tester,
  ) async {
    final poll = Completer<LoginOutcome>();
    final repository = FakeAuthRepository()..pendingPoll = poll;
    final auth = AuthController(repository);
    final login = LoginController(
      repository,
      RecordingLauncher(),
      (outcome) => auth.authenticated(outcome.session),
    );
    addTearDown(repository.events.close);
    addTearDown(auth.dispose);
    addTearDown(login.dispose);
    await auth.restore();
    await login.start('github');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(repository.pollCount, 1);
    final canceled = login.cancel();
    expect(login.challenge, isNull);
    expect(login.busy, isTrue);
    poll.complete(
      LoginAuthenticated(
        AuthSession(
          id: 'late-session',
          user: const AuthUser(
            id: 'user',
            displayName: 'Octocat',
            login: 'octocat',
            providerId: 'github',
          ),
          createdAt: DateTime.utc(2026),
        ),
      ),
    );
    await canceled;
    expect(repository.cancelCount, 1);
    expect(repository.session, isNull);
    expect(auth.session, isNull);
    expect(login.busy, isFalse);
  });

  testWidgets(
    'simulation starts polling and a stream error releases the attempt',
    (tester) async {
      final poll = Completer<LoginOutcome>();
      final repository = FakeAuthRepository()
        ..simulated = true
        ..pendingPoll = poll;
      final launcher = RecordingLauncher();
      final login = LoginController(
        repository,
        launcher,
        (_) => fail('Unexpected login'),
      );
      addTearDown(repository.events.close);
      addTearDown(login.dispose);
      await login.start('github');
      expect(login.polling, isFalse);
      expect(launcher.opened, isEmpty);
      login.simulateAuthorization();
      expect(login.polling, isTrue);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      poll.completeError(StateError('poll failed'));
      await tester.pump();
      expect(repository.cancelCount, 1);
      expect(login.polling, isFalse);
      expect(login.failure, LoginFailure.providerUnavailable);
    },
  );

  testWidgets('retries a timed-out poll and then authenticates', (
    tester,
  ) async {
    final poll = Completer<LoginOutcome>();
    final repository = FakeAuthRepository()..pendingPoll = poll;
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
    AuthSession? authenticated;
    final login = LoginController(
      repository,
      RecordingLauncher(),
      (outcome) => authenticated = outcome.session,
    );
    addTearDown(repository.events.close);
    addTearDown(login.dispose);
    await login.start('github');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    repository.pendingPoll = null;
    repository.outcomes.add(LoginAuthenticated(session));
    poll.completeError(TimeoutException('poll timed out'));
    await tester.pump();
    expect(login.challenge, isNotNull);
    expect(login.failure, isNull);
    expect(repository.cancelCount, 0);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(repository.pollCount, 2);
    expect(authenticated, same(session));
  });
}
