import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/chat_controller.dart';

void main() {
  for (final kind in ['event', 'stream error', 'stream closed']) {
    test('un fallo de fondo marca la sesión no leída ($kind)', () async {
      final gateway = _FakeManagedGateway();
      final background = <String>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
      );
      addTearDown(() => unawaited(gateway.events.close()));
      addTearDown(controller.dispose);
      await controller.prepare();
      await controller.refreshAgents();
      controller.send('hola');
      await controller.open('s2');

      switch (kind) {
        case 'event':
          gateway.emit('s1', ChatEventKind.error);
        case 'stream error':
          gateway.events.addError(StateError('stream failed'));
        case 'stream closed':
          await gateway.events.close();
      }
      await pumpEventQueue();

      expect(controller.hasUnread('s1'), isTrue);
      expect(background, ['s1']);
      expect(gateway.events.hasListener, isFalse);
    });
  }

  test('detiene una sesión activa antes de borrarla y abre otra', () async {
    final gateway = _FakeManagedGateway();
    final controller = ChatController(gateway);
    addTearDown(() => unawaited(gateway.events.close()));
    addTearDown(controller.dispose);
    await controller.prepare();
    await controller.refreshAgents();
    controller.send('hola');
    controller.loading = true;

    await controller.delete('s1');

    expect(gateway.operations, ['stop:s1', 'delete:s1']);
    expect(controller.sessionId, 's2');
    expect(gateway.events.hasListener, isFalse);
  });

  test('termina el turno y cancela el stream ante JSON inválido', () async {
    final gateway = _FakeManagedGateway();
    final controller = ChatController(gateway);
    addTearDown(() => unawaited(gateway.events.close()));
    addTearDown(controller.dispose);
    await controller.prepare();
    await controller.refreshAgents();
    controller.send('hola');
    gateway.emit('s1', ChatEventKind.started);
    gateway.emit('s1', ChatEventKind.action, text: '{');
    await pumpEventQueue();

    expect(controller.running, isFalse);
    expect(controller.error, 'agent_start_failed');
    expect(controller.exchanges.single.status, ChatResponseStatus.failed);
    expect(gateway.events.hasListener, isFalse);
  });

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
      await pumpEventQueue();

      await controller.open('s2');
      expect(controller.sessionId, 's2');

      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await pumpEventQueue();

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
      await pumpEventQueue();

      await controller.open('s2');
      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.failed,
      );
      await pumpEventQueue();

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
      await pumpEventQueue();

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
      await pumpEventQueue();

      await controller.open('s2');
      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await pumpEventQueue();
      expect(controller.hasUnread('s1'), isTrue);

      var notifications = 0;
      controller.addListener(() => notifications++);
      await controller.open('s1');

      expect(controller.sessionId, 's1');
      expect(controller.hasUnread('s1'), isFalse);
      expect(notifications, greaterThan(0));
    },
  );

  test(
    'onResponseFinished informa visible=true para sesión abierta y visible=false en fondo',
    () async {
      final gateway = _FakeManagedGateway();
      addTearDown(() => unawaited(gateway.events.close()));
      final background = <String>[];
      final finished = <(String, bool)>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
        onResponseFinished: (id, {required visible}) =>
            finished.add((id, visible)),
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
      await pumpEventQueue();

      expect(background, isEmpty);
      expect(finished, [('s1', true)]);

      controller.send('otra s1');
      gateway.emit('s1', ChatEventKind.started);
      await pumpEventQueue();
      await controller.open('s2');
      gateway.emit(
        's1',
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await pumpEventQueue();

      expect(controller.hasUnread('s1'), isTrue);
      expect(background, ['s1']);
      expect(finished, [('s1', true), ('s1', false)]);
    },
  );

  testWidgets(
    'sesión detached que termina en segundo plano marca unread y llama callbacks',
    (tester) async {
      final gateway = _FakeManagedGateway()..runningSessions.add('s1');
      addTearDown(() => unawaited(gateway.events.close()));
      final background = <String>[];
      final finished = <(String, bool)>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
        onResponseFinished: (id, {required visible}) =>
            finished.add((id, visible)),
      );
      addTearDown(controller.dispose);

      await controller.prepare();
      await controller.open('s2');

      gateway.runningSessions.remove('s1');
      gateway.messagesBySession['s1'] = [
        {'role': 'user', 'text': 'hola'},
        {'role': 'agent', 'text': 'listo', 'status': 'completed'},
      ];
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(controller.hasUnread('s1'), isTrue);
      expect(background, ['s1']);
      expect(finished, [('s1', false)]);
    },
  );

  testWidgets(
    'sesión detached abierta que termina llama onResponseFinished con visible=true',
    (tester) async {
      final gateway = _FakeManagedGateway()..runningSessions.add('s1');
      addTearDown(() => unawaited(gateway.events.close()));
      final background = <String>[];
      final finished = <(String, bool)>[];
      final controller = ChatController(
        gateway,
        onBackgroundResponse: background.add,
        onResponseFinished: (id, {required visible}) =>
            finished.add((id, visible)),
      );
      addTearDown(controller.dispose);

      await controller.prepare();

      gateway.runningSessions.remove('s1');
      gateway.messagesBySession['s1'] = [
        {'role': 'user', 'text': 'hola'},
        {'role': 'agent', 'text': 'listo', 'status': 'completed'},
      ];
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(controller.hasUnread('s1'), isFalse);
      expect(background, isEmpty);
      expect(finished, [('s1', true)]);
    },
  );
}

class _FakeManagedGateway implements ManagedChatGateway {
  final operations = <String>[];
  String? deleted;
  final runningSessions = <String>{};
  final messagesBySession = <String, List<ChatMap>>{};
  final events = StreamController<ChatEvent>.broadcast();

  void emit(
    String sessionId,
    ChatEventKind kind, {
    ChatResponseStatus? status,
    String? text,
  }) => events.add(
    ChatEvent(sessionId: sessionId, kind: kind, status: status, text: text),
  );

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
  Future<void> stop(String sessionId) async {
    operations.add('stop:$sessionId');
  }

  @override
  Future<String?> branch(String projectId) async => 'main';

  @override
  Future<String> compact(String id) async => 'ok';

  @override
  Future<String> create() async => 's3';

  @override
  Future<void> delete(String id) async {
    operations.add('delete:$id');
    deleted = id;
  }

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
      'running': runningSessions.contains(id),
      'updated_at': 0,
    },
    'messages': messagesBySession[id] ?? <Object?>[],
    'actions': <Object?>[],
    'attachments': <Object?>[],
  };

  @override
  Future<void> rename(String id, String title) async {}

  @override
  Future<List<ChatSessionSummary>> sessions(String search) async => [
    if (deleted != 's1')
      const ChatSessionSummary({
        'id': 's1',
        'title': 'Sesión s1',
        'agent': 'claude_code',
        'model': 'predeterminado',
        'updated_at': 1,
      }),
    const ChatSessionSummary({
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
