import '../../domain/entities/login_challenge.dart';
import '../../domain/enums/login_failure.dart';
import '../../domain/repositories/auth_repository.dart';

class WatchLogin {
  const WatchLogin(this._repository);

  final AuthRepository _repository;

  Stream<LoginOutcome> call(
    LoginChallenge challenge,
    DateTime expiresAt,
  ) async* {
    var delay = challenge.pollInterval;
    while (true) {
      final remaining = expiresAt.difference(DateTime.now());
      final expiresBeforeNextPoll = remaining <= delay;
      await Future<void>.delayed(expiresBeforeNextPoll ? remaining : delay);
      if (expiresBeforeNextPoll || !DateTime.now().isBefore(expiresAt)) {
        // Core expires the attempt independently and purges it on the next login.
        yield const LoginFailed(LoginFailure.expired);
        return;
      }
      final result = await _repository.pollLogin(challenge.attemptId);
      yield result;
      if (result is! LoginPending) return;
      delay = result.nextPollIn;
    }
  }
}
