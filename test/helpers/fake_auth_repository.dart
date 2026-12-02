import 'dart:async';
import 'dart:collection';

import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/identity_provider.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/login_challenge.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/provider_status.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  AuthSession? session;
  final events = StreamController<SessionEvent>.broadcast(sync: true);
  final outcomes = Queue<LoginOutcome>();
  int pollCount = 0;
  int restoreCount = 0;
  int currentCount = 0;
  int cancelCount = 0;
  bool beginFails = false;
  bool simulated = false;
  bool providersFail = false;
  bool restoreFails = false;
  Completer<LoginOutcome>? pendingPoll;

  @override
  Future<List<IdentityProvider>> listProviders() async {
    if (providersFail) throw Exception('providers unavailable');
    return const [
    IdentityProvider('github', 'GitHub', ProviderStatus.enabled),
    IdentityProvider('google', 'Google', ProviderStatus.comingSoon),
    IdentityProvider(
      'password',
      'Correo y contraseña',
      ProviderStatus.comingSoon,
    ),
    ];
  }

  @override
  Future<LoginChallenge> beginLogin(String providerId) async {
    if (beginFails) throw Exception('begin login failed');
    return LoginChallenge(
      attemptId: 'test-attempt',
      expiresIn: const Duration(minutes: 5),
      pollInterval: const Duration(seconds: 1),
      userCode: 'TEST-CODE',
      verificationUri: simulated
          ? null
          : Uri.parse('https://github.com/login/device'),
    );
  }

  @override
  Future<LoginOutcome> pollLogin(String attemptId) async {
    pollCount++;
    final outcome = pendingPoll == null
        ? outcomes.removeFirst()
        : await pendingPoll!.future;
    if (outcome case LoginAuthenticated(:final session)) {
      this.session = session;
      events.add(SessionStarted(session));
    }
    return outcome;
  }

  @override
  Future<AuthSession?> restoreSession() async {
    restoreCount++;
    if (restoreFails) throw const FormatException('Invalid session');
    return session;
  }

  @override
  Future<AuthSession?> currentSession() async {
    currentCount++;
    return session;
  }

  @override
  Future<void> cancelLogin(String attemptId) async {
    cancelCount++;
  }

  @override
  Stream<SessionEvent> sessionEvents() => events.stream;

  @override
  Future<void> logout() async {
    if (session == null) return;
    session = null;
    events.add(const SessionClosed());
  }
}
