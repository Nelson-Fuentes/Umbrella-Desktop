import '../../../../shared/errors/user_message.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../application/vault_feed_gateway.dart';
import '../../application/vault_rules_gateway.dart';

class FeedDialog extends StatefulWidget {
  const FeedDialog({
    super.key,
    required this.projectId,
    required this.gateway,
    required this.loadAgents,
  });

  final String projectId;
  final VaultFeedGateway gateway;
  final Future<List<FeedAgent>> Function() loadAgents;

  @override
  State<FeedDialog> createState() => _FeedDialogState();
}

class _FeedDialogState extends State<FeedDialog> {
  late final _agents = widget.loadAgents();
  late Future<FeedPreview> _preview = widget.gateway.prepareFeed(
    widget.projectId,
  );
  final _customModel = TextEditingController();
  FeedAgent? _agent;
  String _model = '';
  String _effort = '';
  String? _error;
  bool _confirmed = false;
  bool _busy = false;
  static const _custom = '⟨otro modelo⟩';

  @override
  void dispose() {
    _customModel.dispose();
    super.dispose();
  }

  Future<void> _start(FeedAgent agent, FeedPreview preview) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final model = _model == _custom ? _customModel.text.trim() : _model;
      final chat = await widget.gateway.startFeed(
        widget.projectId,
        agent.id,
        model.isEmpty ? null : model,
        _effort.isEmpty ? null : _effort,
        expected: preview.revision,
        confirmed: _confirmed,
      );
      if (mounted) Navigator.of(context).pop<RulesChat>(chat);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = userMessage(error);
          _confirmed = false;
          _preview = widget.gateway.prepareFeed(widget.projectId);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _agents,
    builder: (context, agents) => FutureBuilder(
      future: _preview,
      builder: (context, preview) {
        final available = agents.data ?? const <FeedAgent>[];
        final agent = _agent ?? available.firstOrNull;
        final info = preview.data;
        final efforts = agent?.efforts(_model) ?? const <String, String>{};
        return DialogFrame(
          title: 'Alimentar el Vault',
          content: Column(
            spacing: WorkspaceLayout.sectionGap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'El agente leerá el repositorio de especificaciones y actualizará las notas del Vault.',
              ),
              if (agents.connectionState != ConnectionState.done ||
                  preview.connectionState != ConnectionState.done)
                const LinearProgressIndicator(
                  minHeight: WorkspaceLayout.progressHeight,
                ),
              if (agents.hasError)
                Notice(compact: true, title: userMessage(agents.error!)),
              if (preview.hasError)
                Notice(
                  compact: true,
                  title: userMessage(preview.error!),
                  actions: [
                    TextButton(
                      onPressed: () => setState(
                        () => _preview = widget.gateway.prepareFeed(
                          widget.projectId,
                        ),
                      ),
                      child: const Text('Volver a comprobar'),
                    ),
                  ],
                ),
              if (agents.hasData && available.isEmpty)
                const Notice(
                  compact: true,
                  tone: StatusTone.warning,
                  title: 'No hay agentes disponibles.',
                ),
              if (info != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusChip(
                    label: info.defaultRules
                        ? 'Reglas de SDD Umbrella'
                        : 'Reglas propias del Vault y metodología SDD Umbrella',
                  ),
                ),
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                    title: Text('Áreas pendientes (${info.areas.length})'),
                    subtitle: const Text(
                      'El chat muestra el avance y pide confirmación entre tandas.',
                    ),
                    children: [
                      for (final area in info.areas)
                        ListTile(
                          title: Text(area.path),
                          trailing: Text(area.count.toString()),
                        ),
                    ],
                  ),
                ),
                if (info.warnings.isNotEmpty)
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: CheckboxListTile(
                      value: _confirmed,
                      onChanged: _busy
                          ? null
                          : (value) =>
                                setState(() => _confirmed = value ?? false),
                      title: const Text('Continuar con los cambios detectados'),
                      subtitle: Text(info.warnings.join('\n')),
                    ),
                  ),
              ],
              if (agent != null) ...[
                _selector<FeedAgent>(
                  'Agente',
                  agent,
                  {for (final a in available) a: a.name},
                  (value) => setState(() {
                    _agent = value;
                    _model = '';
                    _effort = '';
                  }),
                ),
                _selector<String>(
                  'Modelo',
                  _model,
                  {
                    '': 'Predeterminado',
                    for (final model in agent.models) model: model,
                    if (agent.freeModelEntry) _custom: 'Otro modelo',
                  },
                  (value) => setState(() {
                    _model = value;
                    _effort = '';
                  }),
                  key: ValueKey(agent.id),
                ),
                if (_model == _custom)
                  TextField(
                    controller: _customModel,
                    enabled: !_busy,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nombre del modelo',
                    ),
                  ),
                if (efforts.isNotEmpty)
                  _selector<String>(
                    'Esfuerzo',
                    _effort,
                    {'': 'Predeterminado', ...efforts},
                    (value) => setState(() => _effort = value),
                    key: ValueKey((agent.id, _model)),
                  ),
              ],
              if (_error case final error?) Notice(compact: true, title: error),
            ],
          ),
          actions: [
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed:
                  _busy ||
                      agent == null ||
                      info == null ||
                      info.areas.isEmpty ||
                      (info.warnings.isNotEmpty && !_confirmed) ||
                      (_model == _custom && _customModel.text.trim().isEmpty)
                  ? null
                  : () => _start(agent, info),
              child: Text(_busy ? 'Abriendo…' : 'Abrir chat'),
            ),
          ],
        );
      },
    ),
  );

  Widget _selector<T>(
    String label,
    T selected,
    Map<T, String> options,
    ValueChanged<T> change, {
    Key? key,
  }) => DropdownButtonFormField<T>(
    key: key,
    initialValue: selected,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in options.entries)
        DropdownMenuItem(value: item.key, child: Text(item.value)),
    ],
    onChanged: _busy
        ? null
        : (value) {
            if (value != null) change(value);
          },
  );
}
