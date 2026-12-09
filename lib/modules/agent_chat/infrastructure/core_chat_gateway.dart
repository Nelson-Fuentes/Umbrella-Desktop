import 'dart:convert';

import '../../../src/rust/api/agent_chat.dart' as native;
import '../application/chat_controller.dart';
import '../application/changes_controller.dart';

class CoreChatGateway implements ManagedChatGateway, SessionChangesGateway {
  const CoreChatGateway();

  @override
  Future<List<ChangeData>> changes(String session) async =>
      _list(await native.listSessionChanges(sessionId: session));

  @override
  Future<ChangeData> diff(
    String session,
    String path,
    bool split,
    int chunk,
  ) async =>
      jsonDecode(
            await native.getChangeDiff(
              sessionId: session,
              path: path,
              split: split,
              chunk: chunk,
            ),
          )
          as ChangeData;

  @override
  Future<ChangeData> preview(String session, String path, int chunk) async =>
      jsonDecode(
            await native.getPreview(
              sessionId: session,
              path: path,
              chunk: chunk,
            ),
          )
          as ChangeData;

  @override
  Future<List<ChatMap>> skills(String agent) async =>
      _list(await native.listChatSkills(agent: agent));

  @override
  Future<String?> branch(String projectId) =>
      native.readChatBranch(projectId: projectId);

  @override
  Future<ChatRoom> prepare() async {
    final room = await native.prepareChatRoom();
    return ChatRoom(
      sessionId: room.sessionId,
      projectId: room.projectId,
      projectName: room.projectName,
      repositoryPath: room.repositoryPath,
      agentAvailable: room.agentAvailable,
    );
  }

  @override
  Stream<ChatEvent> send(String sessionId, String projectId, String text) =>
      sendSelected(
        sessionId,
        projectId,
        text,
        const AgentChoice('claude_code'),
        confirmPartialContext: false,
      );

  @override
  Stream<ChatEvent> sendSelected(
    String sessionId,
    String projectId,
    String text,
    AgentChoice choice, {
    required bool confirmPartialContext,
    List<String> attachments = const [],
  }) async* {
    await for (final event in native.sendChatMessage(
      sessionId: sessionId,
      projectId: projectId,
      text: text,
      agent: choice.agent,
      model: choice.model,
      effort: choice.effort,
      attachments: attachments,
      confirmPartialContext: confirmPartialContext,
    )) {
      final kind = switch (event.kind) {
        'response_started' => ChatEventKind.started,
        'text_delta' => ChatEventKind.delta,
        'message_identified' => ChatEventKind.identified,
        'model_identified' => ChatEventKind.model,
        'model_changed' => ChatEventKind.rerouted,
        'action_updated' => ChatEventKind.action,
        'context_updated' => ChatEventKind.context,
        'usage_updated' => ChatEventKind.usage,
        'changes_updated' => ChatEventKind.changes,
        'compaction_finished' => ChatEventKind.compacted,
        'response_finished' => ChatEventKind.finished,
        'error' => ChatEventKind.error,
        _ => null,
      };
      if (kind == null) continue;
      yield ChatEvent(
        sessionId: event.sessionId,
        kind: kind,
        text: event.text,
        status: switch (event.status) {
          'completed' => ChatResponseStatus.completed,
          'stopped' => ChatResponseStatus.stopped,
          'failed' => ChatResponseStatus.failed,
          'rejected' => ChatResponseStatus.rejected,
          _ => null,
        },
        authenticationRequired: event.authenticationRequired,
        unknownSession: event.unknownSession,
      );
      if (kind == ChatEventKind.finished || kind == ChatEventKind.error) return;
    }
  }

  @override
  Future<void> stop(String sessionId) =>
      native.stopChatResponse(sessionId: sessionId);

  List<ChatMap> _list(String json) =>
      (jsonDecode(json) as List).cast<ChatMap>();

  @override
  Future<List<ChatAgent>> listAgents() async =>
      _list(await native.listChatAgents()).map(ChatAgent.new).toList();

  @override
  Future<void> setEnabled(String agent, bool enabled) =>
      native.setChatAgentEnabled(agent: agent, enabled: enabled);

  @override
  Future<List<ChatSessionSummary>> sessions(String search) async => _list(
    await native.listChatSessions(search: search),
  ).map(ChatSessionSummary.new).toList();

  @override
  Future<String> create() => native.createChatSession();

  @override
  Future<ChatMap> open(String id) async =>
      jsonDecode(await native.openChatSession(id: id)) as ChatMap;

  @override
  Future<void> rename(String id, String title) =>
      native.renameChatSession(id: id, title: title);

  @override
  Future<void> delete(String id) => native.deleteChatSession(id: id);

  @override
  Future<String> compact(String id) => native.compactChatSession(id: id);

  @override
  Future<List<ChatUsage>> usage() async =>
      _list(await native.refreshChatUsage()).map(ChatUsage.new).toList();
}
