import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/identity_provider.dart';
import '../../domain/entities/login_challenge.dart';
import '../../domain/enums/login_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/core_auth_datasource.dart';
import '../mappers/auth_mapper.dart';

class CoreAuthRepository implements AuthRepository {
  const CoreAuthRepository(this._core);

  final CoreAuthDatasource _core;

  @override
  Future<List<IdentityProvider>> listProviders() async =>
      (await _core.listProviders()).map(AuthMapper.provider).toList();

  @override
  Future<AuthSession?> restoreSession() async {
    final view = await _core.restoreSession();
    return view == null ? null : AuthMapper.session(view);
  }

  @override
  Future<AuthSession?> currentSession() async {
    final view = await _core.currentSession();
    return view == null ? null : AuthMapper.session(view);
  }

  @override
  Future<LoginChallenge> beginLogin(String providerId) async {
    try {
      return AuthMapper.challenge(await _core.beginLogin(providerId));
    } on AnyhowException catch (error) {
      if (error.message == 'missing_github_client_id') {
        throw LoginFailure.missingGithubClientId;
      }
      rethrow;
    }
  }

  @override
  Future<LoginOutcome> pollLogin(String attemptId) async =>
      AuthMapper.outcome(await _core.pollLogin(attemptId));

  @override
  Future<void> cancelLogin(String attemptId) => _core.cancelLogin(attemptId);

  @override
  Future<void> logout() => _core.logout();

  @override
  Stream<SessionEvent> sessionEvents() =>
      _core.sessionEvents().map(AuthMapper.event);
}
