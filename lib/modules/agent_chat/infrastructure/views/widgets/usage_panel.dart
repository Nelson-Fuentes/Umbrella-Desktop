import 'package:material_ui/material_ui.dart';
import '../../../../../shared/widgets/icon_action.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../application/chat_controller.dart';

class UsagePanel extends StatelessWidget {
  const UsagePanel({
    super.key,
    required this.chat,
    required this.colors,
    this.localDateTime,
  });
  final ChatController chat;
  final ChatColors colors;
  final DateTime Function(int seconds)? localDateTime;

  @override
  Widget build(BuildContext context) {
    final percent = chat.contextReading?.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ChatLayout.gap,
      children: [
        _card([
          Row(
            children: [
              Expanded(child: _heading('CONTEXTO')),
              IconAction(
                compact: true,
                label: chat.compacting
                    ? 'Resumiendo…'
                    : 'Resumir la conversación',
                icon: Icons.compress,
                onPressed:
                    chat.running || chat.compacting || chat.exchanges.isEmpty
                    ? null
                    : chat.compact,
              ),
            ],
          ),
          _caption(
            percent == null
                ? 'No disponible'
                : '${percent.round()} % de la ventana ocupada',
          ),
          if (percent != null) _bar(percent),
        ]),
        _card([
          _heading('USO'),
          if (chat.agents.isEmpty) _caption('No disponible'),
          for (final agent in chat.agents) ...[
            Text(
              agent.name,
              style: ChatTypography.emphasized.copyWith(color: colors.ink),
            ),
            if (agent.available)
              ..._agentReadings(agent)
            else
              _caption('No disponible'),
          ],
        ]),
      ],
    );
  }

  List<Widget> _agentReadings(ChatAgent agent) {
    final readings = chat.usageReadings.where(
      (reading) => reading.agent == agent.id,
    );
    final groupings = <(String?, String), List<ChatUsage>>{};
    for (final reading in readings) {
      groupings
          .putIfAbsent((reading.model, reading.label), () => [])
          .add(reading);
    }
    if (groupings.keys.every((key) => key.$1 != null)) {
      for (final model in agent.models) {
        if (!groupings.keys.any((key) => key.$1 == model)) {
          groupings[(model, '')] = [];
        }
      }
    }
    if (groupings.isEmpty) {
      return [_window('5 horas', null), _window('Semanal', null)];
    }
    return [
      for (final group in groupings.entries) ...[
        _caption(
          group.key.$1 ??
              'Común a sus modelos${group.key.$2 == agent.name ? '' : ' · ${group.key.$2}'}',
        ),
        _window(
          '5 horas',
          group.value.where((r) => r.window == 'hours').firstOrNull,
        ),
        _window(
          'Semanal',
          group.value.where((r) => r.window == 'weekly').firstOrNull,
        ),
        if (group.value.isNotEmpty)
          _caption(
            'Última lectura: ${_timestamp(group.value.map((r) => r.observedAt).reduce((a, b) => a > b ? a : b))}',
          ),
      ],
    ];
  }

  Widget _window(String label, ChatUsage? reading) {
    final percent = reading?.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ChatLayout.tightGap,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _caption(label),
            Flexible(
              child: _caption(
                percent == null
                    ? 'Este agente no informa su uso'
                    : '${percent.round()} %',
              ),
            ),
          ],
        ),
        if (percent != null) _bar(percent),
        if (reading?.resetAt case final at?)
          _caption('Se renueva: ${_timestamp(at)}'),
      ],
    );
  }

  Widget _bar(double percent) => Builder(
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final color = percent >= 90
          ? scheme.error
          : percent >= 70
          ? const Color(0xFFD99A1E)
          : scheme.primary;
      return Semantics(
        label: '${percent.round()} % usado',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            minHeight: 6,
            color: color,
            backgroundColor: colors.line,
          ),
        ),
      );
    },
  );

  String _timestamp(int seconds) {
    final time =
        localDateTime?.call(seconds) ??
        DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(time.day)}/${two(time.month)} ${two(time.hour)}:${two(time.minute)}';
  }

  Widget _heading(String text) =>
      Text(text, style: ChatTypography.section.copyWith(color: colors.muted));
  Widget _caption(String text) =>
      Text(text, style: ChatTypography.caption.copyWith(color: colors.muted));
  Widget _card(List<Widget> children) => DecoratedBox(
    decoration: BoxDecoration(
      color: colors.card,
      border: Border.all(color: colors.line),
      borderRadius: ChatLayout.cardRadius,
    ),
    child: Padding(
      padding: ChatLayout.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ChatLayout.gap,
        children: children,
      ),
    ),
  );
}
