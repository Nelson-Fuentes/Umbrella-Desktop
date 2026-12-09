import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'chat_views.dart';
export 'chat_views.dart';

class ChatRoom {
  const ChatRoom({
    required this.sessionId,
    required this.projectId,
    required this.projectName,
    required this.repositoryPath,
    required this.agentAvailable,
  });
  final String sessionId;
  final String? projectId;
  final String? projectName;
  final String? repositoryPath;
  final bool agentAvailable;
}

enum ChatEventKind {
  started,
  delta,
  finished,
  error,
  identified,
  model,
  rerouted,
  action,
  context,
  usage,
  compacted,
  changes,
}

enum ChatResponseStatus { streaming, completed, stopped, failed, rejected }

class ChatEvent {
  const ChatEvent({
    required this.sessionId,
    required this.kind,
    this.text,
    this.status,
    this.authenticationRequired = false,
    this.unknownSession = false,
  });
  final String sessionId;
  final ChatEventKind kind;
  final String? text;
  final ChatResponseStatus? status;
  final bool authenticationRequired;
  final bool unknownSession;
}

abstract interface class ChatGateway {
  Future<ChatRoom> prepare();
  Stream<ChatEvent> send(String sessionId, String projectId, String text);
  Future<void> stop(String sessionId);
}

abstract interface class ManagedChatGateway implements ChatGateway {
  Future<List<ChatMap>> skills(String agent);
  Future<String?> branch(String projectId);
  Future<List<ChatAgent>> listAgents();
  Future<void> setEnabled(String agent, bool enabled);
  Future<List<ChatSessionSummary>> sessions(String search);
  Future<String> create();
  Future<ChatMap> open(String id);
  Future<void> rename(String id, String title);
  Future<void> delete(String id);
  Future<String> compact(String id);
  Future<List<ChatUsage>> usage();
  Stream<ChatEvent> sendSelected(
    String id,
    String project,
    String text,
    AgentChoice choice, {
    required bool confirmPartialContext,
    List<String> attachments = const [],
  });
}

class ChatExchange {
  ChatExchange(this.prompt, {this.agent = 'claude_code', this.model});
  final String prompt;
  final String agent;
  String? model;
  String? reroutedModel;
  String? messageId;
  String response = '';
  ChatResponseStatus status = ChatResponseStatus.streaming;
  String? providerMessage;
  bool authenticationRequired = false;
  bool unknownSession = false;
}

class _Conversation {
  final exchanges = <ChatExchange>[];
  final actions = <String, ChatAction>{};
  StreamSubscription<ChatEvent>? events;
  Timer? detachedRefresh;
  AgentChoice choice = const AgentChoice('claude_code');
  AgentChoice previousChoice = const AgentChoice('claude_code');
  String? pendingPrompt;
  String? error;
  String? summary;
  ChatContext? context;
  bool active = false;
  bool stopping = false;
  bool compacting = false;
  bool automaticSummary = false;

  ChatExchange? get latest =>
      pendingPrompt == null ? exchanges.lastOrNull : null;
  bool get busy => active || compacting;
}

class ChatController extends ChangeNotifier {
  ChatController(
    this._gateway, {
    this.onChangesUpdated,
    this.onBackgroundResponse,
    this.onResponseFinished,
  });

  final ChatGateway _gateway;
  final void Function(String session)? onChangesUpdated;
  final void Function(String sessionId)? onBackgroundResponse;
  final void Function(String sessionId, {required bool visible})?
  onResponseFinished;
  final _conversations = <String, _Conversation>{};
  final _unread = <String>{};
  final _usage = <String, ChatUsage>{};
  final _empty = _Conversation();
  Timer? _usageTimer;
  bool _usageLoading = false;
  bool _disposed = false;
  String? _sessionId;
  String? repositoryBranch;
  int _branchRead = 0;
  String? _error;

  ChatRoom? room;
  bool loading = false;
  bool discovering = false;
  List<ChatSessionSummary> sessions = const [];
  List<ChatAgent> agents = const [];
  ManagedChatGateway? get managed =>
      _gateway is ManagedChatGateway ? _gateway : null;
  _Conversation get _selected => _conversations[_sessionId] ?? _empty;
  bool get running => _selected.active;
  bool get hasPendingResponses =>
      _conversations.values.any((conversation) => conversation.busy) ||
      sessions.any(
        (session) => _conversations[session.id]?.busy ?? session.running,
      );
  bool get stopping => _selected.stopping;
  bool get compacting => _selected.compacting;
  bool get awaitingStart => _selected.pendingPrompt != null;
  String? get sessionId => _sessionId;
  bool hasUnread(String sessionId) => _unread.contains(sessionId);
  String? get error => _selected.error ?? _error;
  String? get summary => _selected.summary;
  bool get automaticSummary => _selected.automaticSummary;
  ChatContext? get contextReading => _selected.context;
  List<ChatUsage> get usageReadings => List.unmodifiable(_usage.values);
  List<ChatExchange> get exchanges => List.unmodifiable(_selected.exchanges);
  List<ChatAction> get actions => List.unmodifiable(_selected.actions.values);
  AgentChoice get choice => _selected.choice;
  AgentChoice get previousChoice => _selected.previousChoice;
  bool get canSend =>
      !loading &&
      !_selected.busy &&
      room?.projectId != null &&
      room?.repositoryPath != null &&
      (managed == null
          ? room!.agentAvailable
          : agents.any((agent) => agent.id == choice.agent && agent.available));

  String? get title =>
      sessions.where((session) => session.id == _sessionId).firstOrNull?.title;

  Future<void> prepare({
    bool newSession = false,
    String? initialSession,
  }) async {
    if (loading || (managed == null && running)) return;
    loading = true;
    _error = null;
    _selected.error = null;
    _notify();
    try {
      final gateway = managed;
      if (room == null || !newSession || gateway == null) {
        room = await _gateway.prepare();
      }
      if (_disposed || room == null) return;
      if (gateway != null && room!.projectId != null) {
        unawaited(refreshBranch());
        final id = newSession
            ? await gateway.create()
            : initialSession ?? _sessionId ?? room!.sessionId;
        await _open(id);
        await refreshSessions();
        unawaited(refreshAgents());
      } else if (_sessionId == null || newSession) {
        _selectSession(room!.sessionId);
        _conversations[_sessionId!] = _Conversation();
      }
    } catch (_) {
      _error = 'chat_storage_error';
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> refreshBranch() async {
    final gateway = managed;
    final project = room?.projectId;
    if (gateway == null || project == null) return;
    final read = ++_branchRead;
    String? branch;
    try {
      branch = await gateway.branch(project);
    } catch (_) {
      // A failed lookup is displayed as unavailable.
    }
    if (!_disposed && read == _branchRead && room?.projectId == project) {
      repositoryBranch = branch;
      _notify();
    }
  }

  Future<void> refreshAgents() async {
    final gateway = managed;
    if (gateway == null || room?.projectId == null || discovering) return;
    discovering = true;
    _notify();
    try {
      agents = await gateway.listAgents();
    } catch (_) {
      _error = 'agent_unavailable';
    } finally {
      discovering = false;
      _notify();
    }
  }

  Future<void> setEnabled(ChatAgent agent, bool enabled) async {
    try {
      await managed!.setEnabled(agent.id, enabled);
      await refreshAgents();
    } catch (_) {
      _error = 'agent_unavailable';
      _notify();
    }
  }

  void select(AgentChoice value) {
    if (_selected.busy) return;
    if (value.agent != choice.agent || value.model != choice.model) {
      _selected.context = null;
    }
    _selected.choice = value;
    _selected.error = null;
    _notify();
  }

  Future<void> refreshSessions() async {
    if (_disposed) return;
    final gateway = managed;
    if (gateway == null || room?.projectId == null) return;
    try {
      sessions = await gateway.sessions('');
      _notify();
    } catch (_) {
      _error = 'chat_storage_error';
      _notify();
    }
  }

  Future<void> open(String id) async {
    if (loading || id == _sessionId) return;
    loading = true;
    _notify();
    try {
      await _open(id);
    } catch (_) {
      _error = 'chat_storage_error';
    } finally {
      loading = false;
      _notify();
    }
  }

  void _selectSession(String id) {
    _sessionId = id;
    _unread.remove(id);
  }

  Future<void> _open(String id, {bool background = false}) async {
    if (_hasLiveConversation(id)) {
      if (!background) _selectSession(id);
      return;
    }
    final previous = _conversations[id];
    final wasDetachedActive =
        previous != null && previous.active && !_hasLiveConversation(id);
    final raw = await managed!.open(id);
    if (_disposed) return;
    if (_hasLiveConversation(id)) {
      if (!background) _selectSession(id);
      return;
    }
    final session = ChatSessionSummary(raw['session']! as ChatMap);
    final conversation = _Conversation()
      ..choice = session.choice
      ..previousChoice = session.choice
      ..summary = session.summary
      ..active = session.running;
    if (raw['context'] case final ChatMap data) {
      conversation.context = ChatContext(data);
    }
    for (final data in (raw['actions'] as List).cast<ChatMap>()) {
      final action = ChatAction(data);
      conversation.actions[action.id] = action;
    }
    ChatMap? user;
    for (final message in (raw['messages'] as List).cast<ChatMap>()) {
      if (message['role'] == 'user') {
        user = message;
      } else if (message['role'] == 'agent' && user != null) {
        final details = message['details'] as ChatMap? ?? const {};
        conversation.exchanges.add(
          ChatExchange(
              user['text']! as String,
              agent: message['agent'] as String? ?? session.choice.agent,
              model: message['model'] as String?,
            )
            ..messageId = message['id'] as String?
            ..response = message['text']! as String
            ..providerMessage = details['provider_message'] as String?
            ..reroutedModel = details['rerouted_model'] as String?
            ..authenticationRequired =
                details['authentication_required'] == true
            ..unknownSession = details['unknown_session'] == true
            ..status = ChatResponseStatus.values.byName(
              message['status']! as String,
            ),
        );
        user = null;
      }
    }
    previous?.detachedRefresh?.cancel();
    _conversations[id] = conversation;
    if (!background) _selectSession(id);
    if (conversation.active) {
      conversation.detachedRefresh = Timer(
        const Duration(seconds: 1),
        () => unawaited(_refreshDetached(id)),
      );
    } else if (wasDetachedActive) {
      final status = conversation.exchanges.lastOrNull?.status;
      if (status == ChatResponseStatus.completed ||
          status == ChatResponseStatus.failed) {
        _markResponseFinished(id);
      }
    }
  }

  bool _hasLiveConversation(String id) {
    final cached = _conversations[id];
    return cached != null && (cached.events != null || cached.compacting);
  }

  Future<void> _refreshDetached(String id) async {
    if (_disposed) return;
    try {
      await _open(id, background: true);
      await refreshSessions();
    } catch (_) {
      _error = 'chat_storage_error';
      _notify();
    }
  }

  Future<void> rename(String id, String title) async {
    try {
      await managed!.rename(id, title);
      await refreshSessions();
    } catch (_) {
      _error = 'chat_storage_error';
      _notify();
    }
  }

  Future<void> delete(String id) async {
    try {
      final gateway = managed!;
      final active =
          _conversations[id]?.active ??
          sessions.any((session) => session.id == id && session.running);
      if (active) {
        try {
          await _gateway.stop(id);
        } catch (error) {
          debugPrint('No se pudo detener la sesión antes de borrarla: $error');
        }
      }
      await gateway.delete(id);
      _unread.remove(id);
      final removed = _conversations.remove(id);
      removed?.detachedRefresh?.cancel();
      final events = removed?.events;
      if (events != null) unawaited(events.cancel());
      await refreshSessions();
      if (_sessionId == id) {
        _sessionId = null;
        final remaining = sessions.firstOrNull;
        if (remaining == null) {
          await _open(await gateway.create());
          await refreshSessions();
        } else {
          await _open(remaining.id);
        }
      }
    } catch (_) {
      _error = 'chat_storage_error';
    } finally {
      _notify();
    }
  }

  Future<bool> compact() async {
    final id = _sessionId;
    final gateway = managed;
    final c = _selected;
    if (gateway == null || id == null || c.busy || c.exchanges.isEmpty) {
      return false;
    }
    c.compacting = true;
    c.error = null;
    _notify();
    try {
      c.summary = await gateway.compact(id);
      c.automaticSummary = false;
      c.context = null;
      return true;
    } catch (_) {
      c.error = 'compaction_failed';
      return false;
    } finally {
      c.compacting = false;
      _notify();
    }
  }

  void setUsageVisible(bool visible) {
    if (_disposed) return;
    if (!visible) {
      _usageTimer?.cancel();
      _usageTimer = null;
    } else if (_usageTimer == null && managed != null) {
      _usageTimer = Timer.periodic(
        const Duration(seconds: 60),
        (_) => unawaited(refreshUsage()),
      );
      unawaited(refreshUsage());
    }
  }

  Future<void> refreshUsage() async {
    if (_disposed) return;
    final gateway = managed;
    if (gateway == null || room?.projectId == null || _usageLoading) return;
    _usageLoading = true;
    try {
      for (final reading in await gateway.usage()) {
        final old = _usage[reading.key];
        if (old == null || old.observedAt <= reading.observedAt) {
          _usage[reading.key] = reading;
        }
      }
      _notify();
    } catch (_) {
      // A failed refresh leaves the last readings visible.
    } finally {
      _usageLoading = false;
    }
  }

  void send(
    String text, {
    bool confirmPartialContext = false,
    List<String> attachments = const [],
  }) {
    if (!canSend || (text.trim().isEmpty && attachments.isEmpty)) return;
    final id = _sessionId!;
    final project = room!.projectId!;
    final c = _selected
      ..detachedRefresh?.cancel()
      ..detachedRefresh = null
      ..pendingPrompt = text
      ..active = true
      ..error = null;
    _error = null;
    _notify();
    final stream =
        managed?.sendSelected(
          id,
          project,
          text,
          c.choice,
          confirmPartialContext: confirmPartialContext,
          attachments: attachments,
        ) ??
        _gateway.send(id, project, text);
    c.events = stream.listen(
      (event) {
        if (_disposed || !c.active || event.sessionId != id) return;
        try {
          _receive(c, event);
        } catch (error) {
          if (!c.active) rethrow;
          debugPrint('Evento de chat inválido: $error');
          _finishWithError(c, id, 'agent_start_failed');
        }
      },
      onError: (Object _) {
        if (!_disposed && c.active) {
          _finishWithError(c, id, 'agent_start_failed');
        }
      },
      onDone: () {
        if (!_disposed && c.active) {
          _finishWithError(c, id, 'agent_start_failed');
        }
      },
    );
  }

  void _receive(_Conversation c, ChatEvent event) {
    final exchange = c.latest;
    switch (event.kind) {
      case ChatEventKind.started:
        if (c.pendingPrompt case final prompt?) {
          c.exchanges.add(
            ChatExchange(prompt, agent: c.choice.agent, model: c.choice.model),
          );
          c.previousChoice = c.choice;
          c.pendingPrompt = null;
          unawaited(refreshSessions());
        }
      case ChatEventKind.delta:
        if (exchange != null) exchange.response += event.text ?? '';
      case ChatEventKind.identified:
        exchange?.messageId = event.text;
      case ChatEventKind.model:
        exchange?.model = event.text;
      case ChatEventKind.rerouted:
        exchange?.model = event.text;
        exchange?.reroutedModel = event.text;
      case ChatEventKind.action:
        final action = ChatAction(jsonDecode(event.text!) as ChatMap);
        c.actions[action.id] = action;
      case ChatEventKind.context:
        c.context = ChatContext(jsonDecode(event.text!) as ChatMap);
      case ChatEventKind.usage:
        final reading = ChatUsage(jsonDecode(event.text!) as ChatMap);
        _usage[reading.key] = reading;
      case ChatEventKind.changes:
        onChangesUpdated?.call(event.sessionId);
        return;
      case ChatEventKind.compacted:
        if (event.text case final summary?) {
          c.summary = summary;
          c.automaticSummary = true;
          c.context = null;
        } else {
          c.error = 'compaction_failed';
        }
      case ChatEventKind.finished:
        final status = event.status ?? ChatResponseStatus.failed;
        exchange
          ?..status = status
          ..providerMessage = event.text
          ..authenticationRequired = event.authenticationRequired
          ..unknownSession = event.unknownSession;
        _finish(c);
        if (status == ChatResponseStatus.completed ||
            status == ChatResponseStatus.failed) {
          _markResponseFinished(event.sessionId);
        }
        unawaited(refreshSessions());
        unawaited(refreshUsage());
        unawaited(refreshBranch());
      case ChatEventKind.error:
        _finishWithError(
          c,
          event.sessionId,
          event.text ?? 'agent_start_failed',
        );
        return;
    }
    _notify();
  }

  void _markResponseFinished(String id) {
    final visible = id == _sessionId;
    if (!visible) {
      _unread.add(id);
      onBackgroundResponse?.call(id);
    }
    onResponseFinished?.call(id, visible: visible);
  }

  void _finishWithError(_Conversation c, String id, String code) {
    c.error = code;
    c.latest?.status = ChatResponseStatus.failed;
    _finish(c);
    _markResponseFinished(id);
    unawaited(refreshSessions());
    unawaited(refreshBranch());
    _notify();
  }

  void _finish(_Conversation c) {
    c.pendingPrompt = null;
    c.active = false;
    c.stopping = false;
    final events = c.events;
    c.events = null;
    if (events != null) unawaited(events.cancel());
  }

  Future<void> stop() async {
    final c = _selected;
    final id = _sessionId;
    if (!c.active || c.pendingPrompt != null || c.stopping) return;
    final turn = c.latest;
    c.stopping = true;
    _notify();
    try {
      await _gateway.stop(id!);
      if (c.events == null) {
        c.active = false;
        await _open(id, background: true);
        _notify();
      }
    } catch (_) {
      if (_disposed || !c.active || c.latest != turn) return;
      c.stopping = false;
      c.error = 'stop_failed';
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _usageTimer?.cancel();
    for (final room in _conversations.values) {
      room.detachedRefresh?.cancel();
      final events = room.events;
      if (events != null) unawaited(events.cancel());
    }
    super.dispose();
  }
}
