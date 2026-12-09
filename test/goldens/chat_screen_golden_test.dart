@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/chat_controller.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/chat_screen.dart';

import 'golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    testWidgets('NewRoom en tema $theme', (tester) async {
      await _showChat(tester, _RecordedChat(), dark: dark);
      expect(find.text('¿Qué hacemos hoy en el proyecto?'), findsOneWidget);
      await _compare(tester, 'chat_new_room_$theme.png');
    });

    testWidgets('Main durante una respuesta en tema $theme', (tester) async {
      final gateway = _RecordedChat();
      await _showChat(tester, gateway, dark: dark);
      await _send(tester, gateway);
      gateway.emit(
        ChatEventKind.delta,
        text:
            'Faltan tres comprobaciones antes de planificar:\n\n'
            '• Datos de uso que entrega cada agente.\n'
            '• Tipos de adjunto admitidos.\n'
            '• Una conversación de prueba con cada uno.',
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Detener'), findsOneWidget);
      await _compare(tester, 'chat_main_$theme.png');
    });
  }

  testWidgets('Problems muestra el rechazo original de autenticación', (
    tester,
  ) async {
    final gateway = _RecordedChat();
    await _showChat(tester, gateway, dark: false);
    await _send(tester, gateway);
    gateway.events.add(
      const ChatEvent(
        sessionId: _RecordedChat.sessionId,
        kind: ChatEventKind.finished,
        status: ChatResponseStatus.rejected,
        text: 'Not logged in · Please run /login',
        authenticationRequired: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Agente sin sesión iniciada'), findsOneWidget);
    await _compare(tester, 'chat_problem_claro.png');
  });
}

Future<void> _compare(WidgetTester tester, String file) async {
  final previous = debugDisableShadows;
  debugDisableShadows = false;
  try {
    final window = find.byKey(goldenWindowKey);
    FocusManager.instance.primaryFocus?.unfocus();
    tester.renderObject(window).markNeedsPaint();
    await tester.pumpAndSettle();
    await expectLater(window, matchesGoldenFile(file));
  } finally {
    debugDisableShadows = previous;
  }
}

Future<void> _showChat(
  WidgetTester tester,
  _RecordedChat gateway, {
  required bool dark,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1440, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(() => unawaited(gateway.events.close()));
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      home: RepaintBoundary(
        key: goldenWindowKey,
        child: GoldenChatShell(
          buildChat: (connect) => ChatScreen(
            onSidebarConnection: connect,
            sidebarVisible: true,
            gateway: gateway,
            onConfiguration: () {},
            onBack: () {},
            onOverview: () {},
            onProjects: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (dark) {
    await tester.tap(find.byTooltip('Cambiar a tema oscuro'));
    await tester.pumpAndSettle();
  }
}

Future<void> _send(WidgetTester tester, _RecordedChat gateway) async {
  await tester.enterText(
    find.byType(TextField),
    'Resume qué falta para planificar la especificación 004.',
  );
  await tester.pump();
  await tester.tap(find.byTooltip('Enviar'));
  gateway.emit(ChatEventKind.started);
  await tester.pumpAndSettle();
}

class _RecordedChat implements ChatGateway {
  static const sessionId = 'golden-chat';
  final events = StreamController<ChatEvent>();

  @override
  Future<ChatRoom> prepare() async => const ChatRoom(
    sessionId: sessionId,
    projectId: 'umbrella',
    projectName: 'Umbrella-Specification',
    repositoryPath: '/proyectos/Umbrella-Specification',
    agentAvailable: true,
  );

  @override
  Stream<ChatEvent> send(String sessionId, String projectId, String text) =>
      events.stream;

  @override
  Future<void> stop(String sessionId) async {}

  void emit(ChatEventKind kind, {String? text}) =>
      events.add(ChatEvent(sessionId: sessionId, kind: kind, text: text));
}
