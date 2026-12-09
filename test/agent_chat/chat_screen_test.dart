import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/chat_controller.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/chat_screen.dart';
import 'package:umbrella_desktop/shared/widgets/notice.dart';
import 'package:umbrella_desktop/shared/widgets/surface_card.dart';

void main() {
  testWidgets('Navegación estrecha avisa antes de salir de una respuesta', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(460, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = _FakeGateway();
    addTearDown(() => unawaited(gateway.events.close()));
    final destinations = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          gateway: gateway,
          onConfiguration: () {},
          onBack: () => destinations.add('origen'),
          onOverview: () => destinations.add('vista general'),
          onProjects: () => destinations.add('proyectos'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Volver'));
    await tester.tap(find.byTooltip('Vista general'));
    expect(destinations, ['origen', 'vista general']);
    await tester.enterText(find.byType(TextField), 'Continúa');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    gateway.emit(ChatEventKind.started);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cambiar de proyecto'));
    await tester.pumpAndSettle();
    expect(find.text('Hay respuestas en curso'), findsOneWidget);
    await tester.tap(find.byTooltip('Seguir en el chat'));
    await tester.pumpAndSettle();
    expect(destinations, hasLength(2));
    await tester.tap(find.byTooltip('Cambiar de proyecto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Salir del chat'));
    await tester.pumpAndSettle();
    expect(destinations.last, 'proyectos');
    expect(gateway.stoppedSession, isNull);
  });

  testWidgets('Enter envía, Shift+Enter crece y el IME conserva el borrador', (
    tester,
  ) async {
    final gateway = _FakeGateway();
    addTearDown(() => unawaited(gateway.events.close()));
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(gateway: gateway, onConfiguration: () {}),
      ),
    );
    await tester.pumpAndSettle();
    final editor = find.byType(TextField);
    await tester.tap(editor);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(gateway.prompts, isEmpty);

    await tester.enterText(editor, 'primera');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    final draft = tester.widget<TextField>(editor).controller!;
    expect(draft.text, 'primera\n');
    expect(gateway.prompts, isEmpty);
    draft.value = const TextEditingValue(
      text: 'primera\nsegunda',
      selection: TextSelection.collapsed(offset: 15),
      composing: TextRange(start: 8, end: 15),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(gateway.prompts, isEmpty);
    draft.clearComposing();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(gateway.prompts, ['primera\nsegunda']);
    gateway.emit(ChatEventKind.started);
    await tester.pump();
    await tester.enterText(editor, 'siguiente');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(gateway.prompts, hasLength(1));
  });

  testWidgets('Ctrl N abre una sala y la sugerencia solo prepara el borrador', (
    tester,
  ) async {
    final gateway = _FakeGateway();
    addTearDown(() => unawaited(gateway.events.close()));
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(gateway: gateway, onConfiguration: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(gateway.roomsPrepared, 2);

    await tester.tap(find.text('Resumir las especificaciones'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Resumir las especificaciones',
    );
    expect(gateway.events.hasListener, isFalse);
  });

  testWidgets('Muestra fragmentos, permite detener y conserva lo recibido', (
    tester,
  ) async {
    final gateway = _FakeGateway();
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(gateway: gateway, onConfiguration: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('¿Qué hacemos hoy en el proyecto?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'recuerda paraguas');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    gateway.emit(ChatEventKind.started);
    gateway.emit(ChatEventKind.delta, text: 'Un fragmento');
    await tester.pumpAndSettle();
    expect(find.text('Un fragmento'), findsOneWidget);
    await tester.tap(find.byTooltip('Detener'));
    expect(gateway.stoppedSession, 'room');
    gateway.emit(ChatEventKind.finished, status: ChatResponseStatus.stopped);
    await tester.pumpAndSettle();
    expect(find.text('Respuesta detenida'), findsOneWidget);
    expect(find.text('Un fragmento'), findsOneWidget);
    await tester.tap(find.byTooltip('Cambiar a tema oscuro'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(TextField))).brightness,
      Brightness.dark,
    );
    expect(
      Theme.of(tester.element(find.byType(ChatScreen))).brightness,
      Brightness.light,
    );
    unawaited(gateway.events.close());
  });

  testWidgets('Presenta el mensaje literal de autenticación', (tester) async {
    final gateway = _FakeGateway();
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(gateway: gateway, onConfiguration: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hola');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    gateway.emit(ChatEventKind.started);
    gateway.emit(
      ChatEventKind.finished,
      text: 'Not logged in · Please run /login',
      status: ChatResponseStatus.rejected,
      authenticationRequired: true,
    );
    await tester.pumpAndSettle();
    expect(find.text('Agente sin sesión iniciada'), findsOneWidget);
    expect(find.text('Not logged in · Please run /login'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Reintentar'), findsOneWidget);
    final notice = tester.getRect(
      find.widgetWithText(Notice, 'Agente sin sesión iniciada'),
    );
    final composer = tester.getRect(
      find.ancestor(
        of: find.byType(TextField),
        matching: find.byType(SurfaceCard),
      ),
    );
    expect(notice.bottom, lessThanOrEqualTo(composer.top));
    expect(notice.left, closeTo(composer.left, 1));
    expect(notice.width, closeTo(composer.width, 1));
    unawaited(gateway.events.close());
  });

  testWidgets(
    'Distingue fallo al consultar de incompatibilidad real y permite volver a detectar',
    (tester) async {
      final gateway = _ManagedFakeGateway();
      addTearDown(() => unawaited(gateway.events.close()));
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(gateway: gateway, onConfiguration: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Tiempo agotado al consultar Claude Code'),
        findsOneWidget,
      );
      final detect = find.widgetWithText(OutlinedButton, 'Volver a detectar');
      expect(detect, findsOneWidget);

      await tester.tap(detect);
      await tester.pumpAndSettle();
      expect(gateway.listAgentsCalls, 2);

      await tester.tap(find.textContaining('Claude Code · '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agente'));
      await tester.pumpAndSettle();
      expect(find.text('Tiempo agotado al consultar'), findsOneWidget);
      expect(find.text('Error al consultar el agente'), findsOneWidget);
      expect(find.text('Versión incompatible'), findsOneWidget);
    },
  );

  testWidgets(
    'Compactar y cambiar conserva los adjuntos pendientes al reenviar',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _ManagedFakeGateway(available: true);
      addTearDown(() => unawaited(gateway.events.close()));
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            gateway: gateway,
            onConfiguration: () {},
            chooseAttachments: () async => ['/tmp/imagen.png'],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'hola');
      await tester.pump();
      await tester.tap(find.byTooltip('Enviar'));
      gateway.emit(ChatEventKind.started);
      gateway.emit(
        ChatEventKind.finished,
        status: ChatResponseStatus.completed,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Adjuntar imágenes o archivos'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Revisa esto');
      await tester.pump();
      await tester.tap(find.byTooltip('Enviar'));
      await tester.pump();

      gateway.emit(ChatEventKind.error, text: 'context_too_large');
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Ver opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Resumir la conversación y cambiar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(gateway.sentAttachments.length, 3);
      expect(gateway.sentAttachments[1], ['/tmp/imagen.png']);
      expect(gateway.sentAttachments[2], ['/tmp/imagen.png']);
    },
  );

  testWidgets('La ayuda con las reglas envía el mensaje una sola vez', (
    tester,
  ) async {
    final gateway = _ManagedFakeGateway(available: true);
    addTearDown(() => unawaited(gateway.events.close()));
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          gateway: gateway,
          onConfiguration: () {},
          initialSession: 'room',
          initialDraft: 'Ayúdame con las reglas',
          sendInitialDraft: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(gateway.prompts, ['Ayúdame con las reglas']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _FakeGateway implements ChatGateway {
  final events = StreamController<ChatEvent>.broadcast();
  String? stoppedSession;
  int roomsPrepared = 0;
  final prompts = <String>[];
  final sentAttachments = <List<String>>[];

  @override
  Future<ChatRoom> prepare() async {
    roomsPrepared++;
    return const ChatRoom(
      sessionId: 'room',
      projectId: 'project',
      projectName: 'Proyecto',
      repositoryPath: '/local/proyecto',
      agentAvailable: true,
    );
  }

  @override
  Stream<ChatEvent> send(String sessionId, String projectId, String text) {
    prompts.add(text);
    return events.stream;
  }

  @override
  Future<void> stop(String sessionId) async => stoppedSession = sessionId;

  void emit(
    ChatEventKind kind, {
    String? text,
    ChatResponseStatus? status,
    bool authenticationRequired = false,
  }) => events.add(
    ChatEvent(
      sessionId: 'room',
      kind: kind,
      text: text,
      status: status,
      authenticationRequired: authenticationRequired,
    ),
  );
}

class _ManagedFakeGateway extends _FakeGateway implements ManagedChatGateway {
  _ManagedFakeGateway({this.available = false});
  final bool available;
  int listAgentsCalls = 0;

  @override
  Future<List<ChatAgent>> listAgents() async {
    listAgentsCalls++;
    return [
      ChatAgent({
        'agent': 'claude_code',
        'status': available ? 'available' : 'timed_out',
        'enabled': true,
        'free_model_entry': true,
        'models': <String>[],
      }),
      const ChatAgent({
        'agent': 'codex',
        'status': 'query_failed',
        'enabled': true,
        'free_model_entry': false,
        'models': <String>[],
      }),
      const ChatAgent({
        'agent': 'antigravity',
        'status': 'incompatible',
        'enabled': true,
        'free_model_entry': false,
        'models': <String>[],
      }),
    ];
  }

  @override
  Future<String?> branch(String projectId) async => 'main';

  @override
  Future<String> compact(String id) async => 'ok';

  @override
  Future<String> create() async => 'room';

  @override
  Future<void> delete(String id) async {}

  @override
  Future<ChatMap> open(String id) async => {
    'session': {
      'id': id,
      'project_id': 'project',
      'title': '',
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
  Stream<ChatEvent> sendSelected(
    String id,
    String project,
    String text,
    AgentChoice choice, {
    required bool confirmPartialContext,
    List<String> attachments = const [],
  }) {
    prompts.add(text);
    sentAttachments.add(List.of(attachments));
    return events.stream;
  }

  @override
  Future<List<ChatSessionSummary>> sessions(String search) async => const [];

  @override
  Future<void> setEnabled(String agent, bool enabled) async {}

  @override
  Future<List<ChatMap>> skills(String agent) async => const [];

  @override
  Future<List<ChatUsage>> usage() async => const [];
}
