@Tags(['golden'])
library;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/agent_action.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/widgets/chat_diagram.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/agent_chat/application/chat_controller.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/chat_screen.dart';
import 'package:umbrella_desktop/modules/terminal/infrastructure/views/terminal_panel.dart';

import 'golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);
  test(
    'Actualiza la rama tras un turno y borra la anterior si HEAD se separa',
    () async {
      final gateway = _BranchGateway();
      final chat = ChatController(gateway);
      addTearDown(chat.dispose);
      await chat.prepare();
      await Future<void>.delayed(Duration.zero);
      expect(chat.repositoryBranch, '004-agent-chat');
      chat.send('Continúa');
      await Future<void>.delayed(Duration.zero);
      expect(gateway.reads, 2);
      expect(chat.repositoryBranch, isNull);
    },
  );

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    for (final panel in [
      'uso',
      'selector',
      'agente',
      'esfuerzo',
      'antigravity',
      'sesion',
      'buscar',
      'cambios',
      'contexto',
      'skills',
      'adjuntos',
      'terminal',
      'markdown',
    ]) {
      testWidgets('$panel en tema $theme', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 900);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final transport = _GoldenTerminal();
        await tester.pumpWidget(
          RepaintBoundary(
            key: goldenWindowKey,
            child: MaterialApp(
              theme: appTheme,
              debugShowCheckedModeBanner: false,
              home: GoldenChatShell(
                footer: UserMenu(
                  displayName: 'Nelson',
                  providerName: Future.value('GitHub'),
                  onLogout: () async {},
                ),
                buildChat: (connect) => ChatScreen(
                  onSidebarConnection: connect,
                  sidebarVisible: true,
                  gateway: switch (panel) {
                    'antigravity' => const _AntigravityGateway(),
                    'terminal' => const _TerminalGateway(),
                    'markdown' => const _MarkdownGateway(),
                    _ => const _PanelGateway(),
                  },
                  localDateTime: _fixedLocalTime,
                  chooseAttachments: () async => [
                    '/tmp/captura.png',
                    '/tmp/notas.md',
                  ],
                  buildTerminal: panel != 'terminal'
                      ? null
                      : (commands, attach) => TerminalPanel(
                          commands: commands,
                          onAttachOutput: attach,
                          transport: transport,
                        ),
                  onConfiguration: _noop,
                  onOverview: _noop,
                  onProjects: _noop,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Rama: 004-agent-chat'), findsOneWidget);
        expect(find.text('004-agent-chat'), findsOneWidget);
        final composer = tester.getRect(find.byType(TextField));
        final attach = tester.getRect(
          find.byTooltip('Adjuntar imágenes o archivos'),
        );
        final send = tester.getRect(find.byTooltip('Enviar'));
        expect(attach.left, closeTo(composer.left, 1));
        expect(send.right, closeTo(composer.right, 1));
        if (dark) {
          await tester.tap(find.byTooltip('Cambiar a tema oscuro'));
          await tester.pumpAndSettle();
        }
        switch (panel) {
          case 'terminal':
            await tester.tap(find.byTooltip('Ejecutar en terminal'));
            await tester.pumpAndSettle();
            expect(
              find.text('Ejecutar comando de varias líneas'),
              findsOneWidget,
            );
            expect(transport.pastes, isEmpty);
            expect(transport.writes, isEmpty);
            await tester.tap(find.byTooltip('Ejecutar'));
            await tester.pumpAndSettle();
            expect(transport.pastes, ['pwd\nprintf OK']);
            expect(transport.writes, [
              [5, 21],
              [13],
            ]);
            await tester.tap(find.byTooltip('Nueva terminal'));
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('Uso de modelos'));
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('Terminal'));
            await tester.pumpAndSettle();
            expect(transport.opened, 2);
            expect(find.text('Terminal 2'), findsOneWidget);
            await tester.tap(find.byTooltip('Adjuntar salida'));
            await tester.pumpAndSettle();
            final draft = tester
                .widget<TextField>(find.byType(TextField))
                .controller!
                .text;
            expect(draft, contains('Salida de la terminal:'));
            expect(transport.pastes, hasLength(1));
            expect(transport.writes, hasLength(2));
          case 'adjuntos':
            await tester.tap(find.byTooltip('Adjuntar imágenes o archivos'));
            await tester.pumpAndSettle();
            expect(find.text('captura.png'), findsOneWidget);
            expect(find.byTooltip('Quitar notas.md'), findsOneWidget);
          case 'skills':
            await tester.enterText(find.byType(TextField), '/speckit');
            await tester.pumpAndSettle();
            expect(find.text('/speckit-plan'), findsOneWidget);
          case 'selector':
            await tester.tap(find.text('Claude Code · sonnet'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Más modelos'));
            await tester.pumpAndSettle();
            expect(find.text('Otro modelo'), findsOneWidget);
          case 'agente':
            await tester.tap(find.text('Claude Code · sonnet'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Agente'));
            await tester.pumpAndSettle();
            expect(find.byTooltip('Volver a detectar'), findsOneWidget);
          case 'esfuerzo':
            await tester.tap(find.text('Claude Code · sonnet'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Esfuerzo'));
            await tester.pumpAndSettle();
            expect(find.text('Medio'), findsOneWidget);
          case 'antigravity':
            await tester.tap(find.text('Claude Code · sonnet'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Agente'));
            await tester.pumpAndSettle();
            expect(
              find.text(
                'Antigravity puede modificar archivos sin pedir aprobación.',
              ),
              findsOneWidget,
            );
          case 'sesion':
            await tester.tap(
              find.byTooltip('Renombrar o eliminar sesión').last,
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Eliminar'));
            await tester.pumpAndSettle();
            expect(find.text('Eliminar esta sesión'), findsOneWidget);
          case 'buscar':
            await tester.tap(find.text('Buscar'));
            await tester.pumpAndSettle();
            expect(find.text('Buscar sesiones y acciones'), findsOneWidget);
          case 'cambios':
            await tester.tap(
              find.descendant(
                of: find.byType(AgentActionRow),
                matching: find.byTooltip('Ver cambios'),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byTooltip('Cerrar cambios'), findsOneWidget);
            expect(find.byType(Dialog), findsNothing);
          case 'markdown':
            expect(find.byType(ChatDiagram), findsOneWidget);
            expect(find.byType(Table), findsOneWidget);
          case 'contexto':
            await tester.enterText(
              find.byType(TextField),
              'Continúa con el plan.',
            );
            await tester.pump();
            await tester.tap(find.byTooltip('Enviar'));
            await tester.pumpAndSettle();
            final options = find.widgetWithText(OutlinedButton, 'Ver opciones');
            await tester.ensureVisible(options);
            await tester.tap(options);
            await tester.pumpAndSettle();
            expect(
              find.byTooltip('Resumir la conversación y cambiar'),
              findsOneWidget,
            );
          case 'uso':
            expect(find.text('46 % de la ventana ocupada'), findsOneWidget);
            expect(find.textContaining('Común a sus modelos'), findsOneWidget);
            expect(find.text('Última lectura: 31/12 19:00'), findsOneWidget);
        }
        final old = debugDisableShadows;
        debugDisableShadows = false;
        try {
          final window = find.byKey(goldenWindowKey);
          tester.renderObject(window).markNeedsPaint();
          await tester.pumpAndSettle();
          await expectLater(
            window,
            matchesGoldenFile('chat_${panel}_$theme.png'),
          );
        } finally {
          debugDisableShadows = old;
        }
        if (panel == 'skills') {
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            '/speckit-plan ',
          );
        }
      });
    }
  }
}

class _GoldenTerminal implements TerminalTransport {
  int opened = 0;
  final pastes = <String>[];
  final writes = <Uint8List>[];
  @override
  Stream<TerminalPacket> open() => Stream.multi((events) {
    final id = '${++opened}';
    events.add(
      TerminalPacket(
        id,
        'p',
        true,
        Uint8List.fromList(
          utf8.encode(
            'terminal-$id \$ pwd\r\n/proyectos/Umbrella-Specification\r\n\x1b[?2004hterminal-$id \$ ',
          ),
        ),
      ),
    );
  });
  @override
  Future<void> write(TerminalPacket tab, Uint8List bytes) async =>
      writes.add(bytes);
  @override
  Future<void> resize(TerminalPacket tab, int cols, int rows) async {}
  @override
  Future<void> close(TerminalPacket tab) async {}
  @override
  Future<void> paste(
    TerminalPacket tab,
    String text,
    bool bracketed,
    bool confirmedMultiline,
  ) async {
    pastes.add(text);
  }
}

class _BranchGateway extends _PanelGateway {
  int reads = 0;

  @override
  Future<String?> branch(String projectId) async =>
      ++reads == 1 ? '004-agent-chat' : null;

  @override
  Stream<ChatEvent> sendSelected(
    String id,
    String project,
    String text,
    AgentChoice choice, {
    required bool confirmPartialContext,
    List<String> attachments = const [],
  }) async* {
    yield ChatEvent(sessionId: id, kind: ChatEventKind.started);
    yield ChatEvent(
      sessionId: id,
      kind: ChatEventKind.finished,
      status: ChatResponseStatus.completed,
    );
  }
}

class _AntigravityGateway extends _PanelGateway {
  const _AntigravityGateway();

  @override
  Future<List<ChatAgent>> listAgents() async => const [
    ChatAgent({
      'agent': 'antigravity',
      'status': 'available',
      'enabled': true,
      'version': '1.5.25',
      'models': ['gemini-4-neon'],
      'efforts': {
        'gemini-4-neon': ['low', 'high'],
      },
    }),
  ];
}

class _TerminalGateway extends _PanelGateway {
  const _TerminalGateway();

  @override
  Future<ChatMap> open(String id) async {
    final room = await super.open(id);
    final messages = (room['messages'] as List).cast<ChatMap>();
    return {
      ...room,
      'messages': [
        messages.first,
        {
          ...messages.last,
          'text': 'Puedes revisar la carpeta.\n```bash\npwd\nprintf OK\n```',
        },
      ],
    };
  }
}

class _MarkdownGateway extends _PanelGateway {
  const _MarkdownGateway();

  @override
  Future<ChatMap> open(String id) async {
    final room = await super.open(id);
    final messages = (room['messages'] as List).cast<ChatMap>();
    return {
      ...room,
      'messages': [
        messages.first,
        {
          ...messages.last,
          'text':
              '### Arquitectura de repositorios\n\n'
              '| Proyecto | Función |\n| --- | --- |\n| **Umbrella** | Especificaciones |\n\n'
              '```mermaid\nflowchart LR\n Root["Raíz"] -->|"submódulo"| Vault["Vault"]\n```',
        },
      ],
    };
  }
}

void _noop() {}

DateTime _fixedLocalTime(int seconds) => DateTime.fromMillisecondsSinceEpoch(
  seconds * 1000,
  isUtc: true,
).subtract(const Duration(hours: 5));

class _PanelGateway implements ManagedChatGateway {
  const _PanelGateway();
  @override
  Future<List<ChatMap>> skills(String agent) async => const [
    {
      'name': 'speckit-plan',
      'description': 'Plan de implementación',
      'level': 'project',
    },
  ];
  @override
  Future<String?> branch(String projectId) async => '004-agent-chat';
  static const _session = {
    'id': 'local',
    'title': 'Plan del chat de agentes',
    'agent': 'claude_code',
    'model': 'sonnet',
    'summary': 'Ya se revisó la especificación 004.',
    'running': false,
    'updated_at': 0,
  };
  static const _actions = [
    {
      'id': 'a1',
      'message_id': 'a',
      'kind': 'file_change',
      'description': 'research.md',
      'diff': '+# Investigación\n-Notas preliminares',
      'outcome': 'done',
    },
    {
      'id': 'a2',
      'message_id': 'a',
      'kind': 'command',
      'description': 'pwd',
      'outcome': 'denied',
    },
  ];

  @override
  Future<ChatRoom> prepare() async => const ChatRoom(
    sessionId: 'local',
    projectId: 'p',
    projectName: 'Umbrella-Specification',
    repositoryPath: '/proyectos/Umbrella-Specification',
    agentAvailable: true,
  );
  @override
  Future<List<ChatAgent>> listAgents() async => const [
    ChatAgent({
      'agent': 'claude_code',
      'status': 'available',
      'enabled': true,
      'version': '2.1.328',
      'models': ['sonnet', 'opus'],
      'efforts': {
        'sonnet': ['low', 'medium', 'high'],
      },
      'free_model_entry': true,
    }),
    ChatAgent({
      'agent': 'codex',
      'status': 'available',
      'enabled': true,
      'version': '0.172.0',
      'models': ['gpt-5.4'],
    }),
  ];
  @override
  Future<List<ChatSessionSummary>> sessions(String search) async => const [
    ChatSessionSummary(_session),
    ChatSessionSummary({
      'id': 'older',
      'title': 'Revisar tareas de la 003',
      'agent': 'codex',
      'running': true,
      'updated_at': 0,
    }),
  ];
  @override
  Future<ChatMap> open(String id) async => const {
    'session': _session,
    'actions': _actions,
    'messages': [
      {
        'id': 'u',
        'role': 'user',
        'text': 'Resume qué falta para planificar la especificación 004.',
      },
      {
        'id': 'a',
        'role': 'agent',
        'agent': 'claude_code',
        'model': 'sonnet',
        'text': 'Queda revisar el plan y las pruebas.',
        'status': 'completed',
      },
    ],
    'context': {'used_tokens': 46, 'window_tokens': 100},
  };
  @override
  Future<List<ChatUsage>> usage() async => const [
    ChatUsage({
      'agent': 'codex',
      'limit_label': 'Codex',
      'window': 'hours',
      'used_percent': 38,
      'observed_at': 0,
    }),
    ChatUsage({
      'agent': 'codex',
      'limit_label': 'Codex',
      'window': 'weekly',
      'used_percent': 81,
      'observed_at': 0,
    }),
  ];
  @override
  Future<String> create() async => 'local';
  @override
  Future<void> rename(String id, String title) async {}
  @override
  Future<void> delete(String id) async {}
  @override
  Future<void> setEnabled(String agent, bool enabled) async {}
  @override
  Future<String> compact(String id) async => 'Resumen de prueba';
  @override
  Future<void> stop(String id) async {}
  @override
  Stream<ChatEvent> send(String id, String project, String text) =>
      const Stream.empty();
  @override
  Stream<ChatEvent> sendSelected(
    String id,
    String project,
    String text,
    AgentChoice choice, {
    required bool confirmPartialContext,
    List<String> attachments = const [],
  }) async* {
    yield ChatEvent(
      sessionId: id,
      kind: ChatEventKind.error,
      text: 'context_too_large',
    );
  }
}
