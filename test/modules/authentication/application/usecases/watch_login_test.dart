import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/authentication/application/usecases/watch_login.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/login_failure.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';

import '../../../../helpers/fake_auth_repository.dart';

void main() {
  testWidgets(
    'expires without another poll when the next interval exceeds the deadline',
    (tester) async {
      final repository = FakeAuthRepository();
      addTearDown(repository.events.close);
      final challenge = await repository.beginLogin('github');
      final outcomes = <LoginOutcome>[];
      final subscription = WatchLogin(repository)(
        challenge,
        DateTime.now().add(const Duration(milliseconds: 500)),
      ).listen(outcomes.add);
      addTearDown(subscription.cancel);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        outcomes.single,
        isA<LoginFailed>().having(
          (outcome) => outcome.reason,
          'reason',
          LoginFailure.expired,
        ),
      );
      expect(repository.pollCount, 0);
    },
  );

  for (final terminal in [
    const LoginFailed(LoginFailure.denied),
    LoginAuthenticated(
      AuthSession(
        id: 'session',
        user: const AuthUser(
          id: 'user',
          displayName: 'Octocat',
          login: 'octocat',
          providerId: 'github',
        ),
        createdAt: DateTime.utc(2026),
      ),
    ),
  ]) {
    testWidgets(
      'watch waits for the intervals and stops on ${terminal.runtimeType}',
      (tester) async {
        final repository = FakeAuthRepository();
        addTearDown(repository.events.close);
        final challenge = await repository.beginLogin('github');
        final pending = LoginPending(const Duration(seconds: 3));
        repository.outcomes.addAll([pending, terminal]);
        final outcomes = <LoginOutcome>[];
        var done = false;
        final subscription = WatchLogin(repository)(
          challenge,
          DateTime.now().add(challenge.expiresIn),
        ).listen(outcomes.add, onDone: () => done = true);
        addTearDown(subscription.cancel);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 999));
        expect(repository.pollCount, 0);
        await tester.pump(const Duration(milliseconds: 1));
        expect(outcomes, [pending]);
        await tester.pump(const Duration(milliseconds: 2999));
        expect(repository.pollCount, 1);
        await tester.pump(const Duration(milliseconds: 1));
        expect(outcomes, [pending, terminal]);
        expect(done, isTrue);
        await tester.pump(const Duration(seconds: 5));
        expect(repository.pollCount, 2);
      },
    );
  }
}
