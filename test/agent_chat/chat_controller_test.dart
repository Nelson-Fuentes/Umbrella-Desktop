import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/chat_controller.dart';

void main() {
  test(
    'finished en sesión no abierta marca unread y llama a onBackgroundResponse',
    () async {
      final gateway = _FakeManagedGateway();
      addTearDown(() => unawaited(gateway.events.close()));
      final background = <String>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
      );
      addTearDown(controller.dispose);

      await controller.prepare();
      await controller.refreshAgents();
      controller.send('hola s1');
      gateway.emit('s1', ChatEventKind.started);
      await Future<void>.delayed(Duration.zero);

      await controller.open('s2');
      expect(controller.sessionId, 's2');

      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.hasUnread('s1'), isTrue);
      expect(controller.hasUnread('s2'), isFalse);
      expect(background, ['s1']);
    },
  );

  test(
    'finished con status failed en sesión no abierta marca unread y llama al callback',
    () async {
      final gateway = _FakeManagedGateway();
      addTearDown(() => unawaited(gateway.events.close()));
      final background = <String>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
      );
      addTearDown(controller.dispose);

      await controller.prepare();
      await controller.refreshAgents();
      controller.send('hola s1');
      gateway.emit('s1', ChatEventKind.started);
      await Future<void>.delayed(Duration.zero);

      await controller.open('s2');
      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.failed,
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.hasUnread('s1'), isTrue);
      expect(background, ['s1']);
    },
  );

  test(
    'finished en la sesión abierta no marca unread ni llama al callback',
    () async {
      final gateway = _FakeManagedGateway();
      addTearDown(() => unawaited(gateway.events.close()));
      final background = <String>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
      );
      addTearDown(controller.dispose);

      await controller.prepare();
      await controller.refreshAgents();
      controller.send('hola s1');
      gateway.emit('s1', ChatEventKind.started);
      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.hasUnread('s1'), isFalse);
      expect(background, isEmpty);
    },
  );

  test(
    'abrir una sesión con respuesta nueva limpia unread y notifica',
    () async {
      final gateway = _FakeManagedGateway();
      addTearDown(() => unawaited(gateway.events.close()));
      final controller = ChatController(gateway);
      addTearDown(controller.dispose);

      await controller.prepare();
      await controller.refreshAgents();
      controller.send('hola s1');
      gateway.emit('s1', ChatEventKind.started);
      await Future<void>.delayed(Duration.zero);

      await controller.open('s2');
      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.hasUnread('s1'), isTrue);

      var notifications = 0;
      controller.addListener(() => notifications++);
      await controller.open('s1');

      expect(controller.sessionId, 's1');
      expect(controller.hasUnread('s1'), isFalse);
      expect(notifications, greaterThan(0));
    },
  );
}

class _FakeManagedGateway implements ManagedChatGateway {
  final events = StreamController<ChatEvent>.broadcast();

  void emit(
    String sessionId,
    ChatEventKind kind, {
    ChatResponseStatus? status,
  }) => events.add(ChatEvent(sessionId: sessionId, kind: kind, status: status));

  @override
  Future<ChatRoom> prepare() async => const ChatRoom(
    sessionId: 's1',
    projectId: 'project',
    projectName: 'Proyecto',
    repositoryPath: '/local/proyecto',
    agentAvailable: true,
  );

  @override
  Stream<ChatEvent> send(String sessionId, String projectId, String text) =>
      events.stream;

  @override
  Stream<ChatEvent> sendSelected(
    String id,
    String project,
    String text,
    AgentChoice choice, {
    required bool confirmPartialContext,
    List<String> attachments = const [],
  }) => events.stream;

  @override
  Future<void> stop(String sessionId) async {}

  @override
  Future<String?> branch(String projectId) async => 'main';

  @override
  Future<String> compact(String id) async => 'ok';

  @override
  Future<String> create() async => 's3';

  @override
  Future<void> delete(String id) async {}

  @override
  Future<List<ChatAgent>> listAgents() async => [
    const ChatAgent({
      'agent': 'claude_code',
      'status': 'available',
      'enabled': true,
      'free_model_entry': true,
      'models': <String>[],
    }),
  ];

  @override
  Future<ChatMap> open(String id) async => {
    'session': {
      'id': id,
      'project_id': 'project',
      'title': 'Sesión $id',
      'agent': 'claude_code',
      'model': 'predeterminado',
      'updated_at': 0,
    },
    'messages': <Object?>[],
    'actions': <Object?>[],
    'attachments': <Object?>[],
  };

  @override
  Future<void> rename(String id, String title) async {}

  @override
  Future<List<ChatSessionSummary>> sessions(String search) async => const [
    ChatSessionSummary({
      'id': 's1',
      'title': 'Sesión s1',
      'agent': 'claude_code',
      'model': 'predeterminado',
      'updated_at': 1,
    }),
    ChatSessionSummary({
      'id': 's2',
      'title': 'Sesión s2',
      'agent': 'claude_code',
      'model': 'predeterminado',
      'updated_at': 2,
    }),
  ];

  @override
  Future<void> setEnabled(String agent, bool enabled) async {}

  @override
  Future<List<ChatMap>> skills(String agent) async => const [];

  @override
  Future<List<ChatUsage>> usage() async => const [];
}
