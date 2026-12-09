import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/enums/auth_status.dart';
import '../../domain/repositories/auth_repository.dart';
import '../usecases/logout.dart';
import '../usecases/restore_session.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    _events = _repository.sessionEvents().listen(
      _onEvent,
      onError: (Object _) => unawaited(_reconcile()),
      onDone: () => unawaited(_reconcile()),
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<SessionEvent> _events;
  AuthStatus _status = AuthStatus.unknown;
  AuthSession? _session;
  bool _expired = false;
  bool _disposed = false;
  int _revision = 0;
  Future<void>? _restore;
  Future<String?>? _providerName;

  AuthStatus get status => _status;
  AuthSession? get session => _session;
  bool get expired => _expired;

  Future<String?> get providerName {
    final cached = _providerName;
    if (cached != null) return cached;
    final request = _readProviderName();
    _providerName = request;
    unawaited(
      request.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_providerName, request)) _providerName = null;
        },
      ),
    );
    return request;
  }

  Future<String?> _readProviderName() async {
    final providerId = _session?.user.providerId;
    final providers = await _repository.listProviders();
    for (final provider in providers) {
      if (provider.id == providerId) return provider.displayName;
    }
    return null;
  }

  Future<void> logout() async {
    final revision = _revision;
    await Logout(_repository)();
    if (revision == _revision) _setSession(null);
  }

  void sessionUnavailable(String sessionId) {
    if (_session?.id == sessionId) _setSession(null, expired: true);
  }

  Future<void> restore() =>
      _restore ??= _restoreSession().onError((Object error, StackTrace stack) {
        _restore = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<void> _restoreSession() async {
    final revision = _revision;
    final restored = await RestoreSession(_repository)();
    if (revision == _revision) _setSession(restored);
  }

  Future<void> refresh() => _reconcile();

  Future<void> _reconcile() async {
    // Startup uses restore, and a login can only enter through its active poll.
    if (_disposed || _status != AuthStatus.authenticated) return;
    final revision = _revision;
    final AuthSession? current;
    try {
      current = await _repository.currentSession();
    } catch (_) {
      return;
    }
    if (revision == _revision &&
        _status == AuthStatus.authenticated &&
        current?.id != _session?.id) {
      _setSession(current, expired: current == null);
    }
  }

  void authenticated(AuthSession session) => _setSession(session);

  void _onEvent(SessionEvent event) {
    switch (event) {
      case SessionStarted(:final session):
        // Restore and the active poll are the only ways to enter a session.
        if (_status == AuthStatus.authenticated && _session?.id != session.id) {
          unawaited(_reconcile());
        }
      case SessionExpired():
        _setSession(null, expired: true);
      case SessionClosed():
        _setSession(null);
      case SessionEventsLagged():
        unawaited(_reconcile());
    }
  }

  void _setSession(AuthSession? session, {bool expired = false}) {
    if (_disposed) return;
    final status = session == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    if (_session == session && _expired == expired && _status == status) return;
    _revision++;
    if (_session?.user.providerId != session?.user.providerId) {
      _providerName = null;
    }
    _session = session;
    _status = status;
    _expired = expired;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_events.cancel());
    super.dispose();
  }
}
