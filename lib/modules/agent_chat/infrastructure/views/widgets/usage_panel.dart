import 'package:material_ui/material_ui.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';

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
      spacing: WorkspaceLayout.sectionGap,
      children: [
        _section([
          Row(
            children: [
              Expanded(child: _heading('Contexto')),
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
          if (percent == null)
            const StateCard.empty(title: 'No disponible', compact: true)
          else ...[
            _caption('${percent.round()} % de la ventana ocupada'),
            _bar(percent),
          ],
        ]),
        const Divider(height: ChatLayout.lineWidth),
        _section([
          _heading('Uso'),
          if (chat.agents.isEmpty)
            const StateCard.empty(title: 'No disponible', compact: true),
          for (final (index, agent) in chat.agents.indexed) ...[
            if (index > 0) const SizedBox(height: ChatLayout.rowGap),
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
    final tone = percent == null || percent < 70
        ? StatusTone.neutral
        : percent >= 90
        ? StatusTone.error
        : StatusTone.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ChatLayout.tightGap,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _caption(label),
            Flexible(
              child: switch (percent) {
                null => _caption('Este agente no informa su uso'),
                _ when tone != StatusTone.neutral => StatusChip(
                  label: '${percent.round()} % · cerca del límite',
                  tone: tone,
                  icon: Icons.warning_amber_outlined,
                ),
                _ => _caption('${percent.round()} %'),
              },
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
          ? colors.warningInk
          : scheme.primary;
      return Semantics(
        label: '${percent.round()} % usado',
        child: ClipRRect(
          borderRadius: WorkspaceLayout.statusRadius,
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            minHeight: ChatLayout.usageProgressHeight,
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

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(
      text,
      style: BrandTypography.sectionTitle.copyWith(color: colors.ink),
    ),
  );
  Widget _caption(String text) =>
      Text(text, style: ChatTypography.caption.copyWith(color: colors.muted));
  Widget _section(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: ChatLayout.gap,
    children: children,
  );
}
