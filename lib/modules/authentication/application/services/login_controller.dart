import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/entities/identity_provider.dart';
import '../../domain/entities/login_challenge.dart';
import '../../domain/enums/login_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../ports/url_launcher_port.dart';
import '../usecases/cancel_login.dart';
import '../usecases/start_login.dart';
import '../usecases/watch_login.dart';

class LoginController extends ChangeNotifier {
  LoginController(this._repository, UrlLauncherPort launcher, this._onLogin)
    : _startLogin = StartLogin(_repository, launcher);

  final AuthRepository _repository;
  final StartLogin _startLogin;
  final void Function(LoginAuthenticated) _onLogin;
  StreamSubscription<LoginOutcome>? _poll;
  Timer? _retryTimer;
  Duration _retryDelay = const Duration(seconds: 2);
  LoginChallenge? _challenge;
  DateTime? _expiresAt;
  LoginFailure? _failure;
  bool _busy = false;
  bool _disposed = false;
  bool _browserFailed = false;
  int _revision = 0;

  LoginChallenge? get challenge => _challenge;
  LoginFailure? get failure => _failure;
  bool get busy => _busy;
  bool get polling => _poll != null || _retryTimer != null;
  bool get browserFailed => _browserFailed;

  Future<List<IdentityProvider>> listProviders() => _repository.listProviders();

  Future<void> start(String providerId) async {
    if (_busy || _challenge != null || _disposed) return;
    final revision = ++_revision;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      final (:challenge, :browserFailed, :expiresAt) = await _startLogin(
        providerId,
      );
      if (_disposed || revision != _revision) {
        await _cancelUnobservedAttempt(challenge);
        return;
      }
      _challenge = challenge;
      _retryDelay = const Duration(seconds: 2);
      _expiresAt = expiresAt;
      _browserFailed = browserFailed;
      if (challenge.verificationUri != null) _watch(challenge, revision);
    } on LoginFailure catch (failure) {
      if (revision == _revision) _failure = failure;
    } on Exception {
      if (revision == _revision) _failure = LoginFailure.providerUnavailable;
    } finally {
      if (!_disposed && revision == _revision) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  void simulateAuthorization() {
    final challenge = _challenge;
    if (_disposed ||
        challenge == null ||
        challenge.verificationUri != null ||
        polling) {
      return;
    }
    _watch(challenge, _revision);
    notifyListeners();
  }

  void _watch(LoginChallenge challenge, int revision) {
    _poll = WatchLogin(_repository)(challenge, _expiresAt!).listen(
      (outcome) => _onOutcome(outcome, revision),
      cancelOnError: true,
      onError: (Object error) {
        if (_disposed || revision != _revision) return;
        switch (error) {
          case SocketException() || TimeoutException() || HttpException():
            unawaited(_retryWatch(challenge, revision));
          default:
            unawaited(
              _cancelAttempt(challenge, LoginFailure.providerUnavailable),
            );
        }
      },
    );
  }

  Future<void> _retryWatch(LoginChallenge challenge, int revision) async {
    await _poll?.cancel();
    if (_disposed || revision != _revision) return;
    _poll = null;
    final remaining = _expiresAt!.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      await _cancelAttempt(challenge, LoginFailure.providerUnavailable);
      return;
    }
    final delay = _retryDelay;
    _retryDelay = Duration(seconds: (delay.inSeconds * 2).clamp(2, 15));
    final expiresBeforeRetry = remaining <= delay;
    _retryTimer = Timer(expiresBeforeRetry ? remaining : delay, () {
      _retryTimer = null;
      if (_disposed || revision != _revision) return;
      if (expiresBeforeRetry || !DateTime.now().isBefore(_expiresAt!)) {
        unawaited(_cancelAttempt(challenge, LoginFailure.providerUnavailable));
      } else {
        _watch(challenge, revision);
      }
    });
  }

  Future<void> openVerificationUri() async {
    final challenge = _challenge;
    if (challenge == null) return;
    final opened = await _startLogin.openVerificationUri(challenge);
    if (_disposed || !identical(_challenge, challenge)) return;
    _browserFailed = !opened;
    notifyListeners();
  }

  Future<void> cancel() {
    final challenge = _challenge;
    return challenge == null ? Future<void>.value() : _cancelAttempt(challenge);
  }

  Future<void> _cancelAttempt(
    LoginChallenge challenge, [
    LoginFailure? failure,
  ]) async {
    ++_revision;
    _retryTimer?.cancel();
    _retryTimer = null;
    _challenge = null;
    _busy = true;
    notifyListeners();
    final cancelPoll = _poll?.cancel();
    _poll = null;
    try {
      try {
        await CancelLogin(_repository)(challenge.attemptId);
      } finally {
        // Core can already have taken the attempt and begun committing it.
        if (cancelPoll != null) {
          await cancelPoll;
          await _repository.logout();
        }
      }
    } catch (_) {
      failure = LoginFailure.providerUnavailable;
    } finally {
      _failure = failure;
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  void retry() {
    _failure = null;
    notifyListeners();
  }

  void _onOutcome(LoginOutcome outcome, int revision) {
    if (_disposed || revision != _revision) return;
    if (outcome is LoginPending) {
      _retryDelay = const Duration(seconds: 2);
      return;
    }
    _poll = null;
    if (outcome is LoginFailed &&
        outcome.reason == LoginFailure.expired &&
        _retryDelay > const Duration(seconds: 2)) {
      unawaited(_cancelAttempt(_challenge!, LoginFailure.providerUnavailable));
      return;
    }
    _challenge = null;
    if (outcome case LoginFailed(:final reason)) _failure = reason;
    if (outcome is LoginAuthenticated) _onLogin(outcome);
    if (!_disposed) notifyListeners();
  }

  Future<void> _cancelUnobservedAttempt(LoginChallenge challenge) async {
    try {
      await CancelLogin(_repository)(challenge.attemptId);
    } catch (error) {
      debugPrint('No se pudo cancelar el inicio de sesión: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    unawaited(_poll?.cancel());
    final challenge = _challenge;
    if (challenge != null) unawaited(_cancelUnobservedAttempt(challenge));
    super.dispose();
  }
}
