import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../application/agent_rules_gateway.dart';
import '../../application/vault_rules_gateway.dart';
import 'rules_merge_dialog.dart';

class RulesEditor extends StatefulWidget {
  const RulesEditor({
    super.key,
    required this.projectId,
    required this.gateway,
    required this.loadAgents,
    required this.onOpenChat,
    required this.onClose,
    this.agentRulesGateway,
  });

  final String projectId;
  final VaultRulesGateway gateway;
  final AgentRulesGateway? agentRulesGateway;
  final Future<List<RulesAgent>> Function() loadAgents;
  final FutureOr<void> Function(RulesChat) onOpenChat;
  final VoidCallback onClose;

  @override
  State<RulesEditor> createState() => _RulesEditorState();
}

class _RulesEditorState extends State<RulesEditor> {
  final _editor = TextEditingController();
  late Future<VaultRules?> _loading;
  late final Future<List<RulesAgent>> _agents = widget.loadAgents();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loading = _read();
  }

  Future<VaultRules?> _read() async {
    final rules = await widget.gateway.readRules(widget.projectId);
    if (mounted && rules != null) _editor.text = rules.content;
    return rules;
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<void> _save(VaultRules rules) async {
    final proposal = _editor.text;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          rules.reviewed ? 'Cambiar reglas revisadas' : 'Aprobar reglas',
        ),
        content: Text(
          rules.reviewed
              ? 'Se reemplazará el texto revisado de ${rules.path} por la propuesta del editor.'
              : 'Se guardará el texto del editor en ${rules.path}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Aprobar y guardar'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    await _run(() async {
      final saved = await widget.gateway.saveRules(
        widget.projectId,
        rules,
        proposal,
        confirmReviewed: rules.reviewed,
      );
      if (!mounted) return;
      _editor.text = saved.content;
      setState(() => _loading = Future.value(saved));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Reglas guardadas.')));
    });
  }

  Future<void> _startChat(String agent, String? model) => _run(() async {
    final chat = await widget.gateway.startRulesChat(
      widget.projectId,
      agent,
      model,
      _editor.text,
    );
    if (!mounted) return;
    final before = (await _loading)?.content;
    if (!mounted) return;
    final returned = widget.onOpenChat(chat);
    if (returned is Future) unawaited(returned.then((_) => _reload(before)));
  });

  /// El agente puede haber escrito el archivo mientras el chat estaba abierto.
  Future<void> _reload(String? before) async {
    if (!mounted) return;
    final rules = await widget.gateway.readRules(widget.projectId);
    if (!mounted || rules == null || rules.content == before) return;
    _editor.text = rules.content;
    setState(() => _loading = Future.value(rules));
  }

  Future<void> _mergeAgentRules(AgentRulesGateway gateway) async {
    final result = await showDialog<RulesLinkOutcome>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: false,
      builder: (_) => RulesMergeDialog(
        load: () => gateway.proposeRulesMerge(widget.projectId),
        save: (merge, content, synchronized) => gateway.linkRuleFiles(
          widget.projectId, merge, content, synchronized: synchronized,
        ),
        agentHelp: (proposal) => _AgentHelp(
          agents: _agents,
          busy: _busy,
          onStart: (agent, model) async {
            try {
              final chat = await gateway.startAgentRulesChat(
                widget.projectId, agent, model, proposal(),
              );
              if (mounted) widget.onOpenChat(chat);
            } catch (error) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error.toString())),
                );
              }
            }
          },
        ),
      ),
    );
    if (!mounted || result == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result == RulesLinkOutcome.linked
          ? 'Archivos de agentes vinculados.'
          : 'Copias de las reglas sincronizadas.'),
    ));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<VaultRules?>(
    future: _loading,
    builder: (context, snapshot) {
      final rules = snapshot.data;
      return Scaffold(
        backgroundColor: context.brand.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Reglas del Vault'),
          actions: [
            if (widget.agentRulesGateway case final gateway? when rules != null)
              TextButton.icon(
                onPressed: _busy ? null : () => _mergeAgentRules(gateway),
                icon: const Icon(Icons.rule),
                label: const Text('Reglas de los agentes'),
              ),
            IconAction(
              label: 'Cerrar editor',
              icon: Icons.close,
              compact: true,
              onPressed: _busy ? null : widget.onClose,
            ),
            if (rules != null)
              ValueListenableBuilder(
                valueListenable: _editor,
                builder: (context, value, _) {
                  return IconAction(
                  label: 'Guardar reglas',
                  icon: Icons.check,
                  compact: true,
                  filled: true,
                  onPressed:
                      _busy ||
                          value.text.trim().isEmpty ||
                          (value.text == rules.content &&
                              !rules.draft &&
                              !rules.isDefault)
                      ? null
                      : () => _save(rules),
                  );
                },
              ),
            const SizedBox(width: 16),
          ],
        ),
        body: switch (snapshot.connectionState) {
          ConnectionState.waiting when rules == null => const Center(
            child: CircularProgressIndicator(),
          ),
          _ when snapshot.hasError => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('No se pudieron leer las reglas. ${snapshot.error}'),
                TextButton(
                  onPressed: () => setState(() => _loading = _read()),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
          _ when rules == null => const Center(
            child: Text('Vincula el Vault para editar sus reglas.'),
          ),
          _ => _body(context, rules),
        },
      );
    },
  );

  Widget _body(BuildContext context, VaultRules rules) {
    final markdown = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    rules.path,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
                const Text('Markdown'),
              ],
            ),
            const Divider(height: 1),
            TextField(
              controller: _editor,
              enabled: !_busy,
              minLines: 14,
              maxLines: 14,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Reglas de estructura',
              ),
            ),
          ],
        ),
      ),
    );
    final help = _AgentHelp(agents: _agents, busy: _busy, onStart: _startChat);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reglas del Vault',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const Text(
                'Organiza las carpetas, los tipos de nota y los enlaces. '
                'Las reglas propias del Vault tienen prioridad sobre las de SDD Umbrella.',
              ),
              if (rules.isDefault || rules.draft)
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(
                      rules.draft
                          ? 'Propuesta pendiente de aprobación'
                          : 'Este Vault aún no tiene reglas propias',
                    ),
                    subtitle: const Text(
                      'Se aplican las reglas de SDD Umbrella hasta que apruebes las tuyas.',
                    ),
                  ),
                ),
              if (rules.reviewed)
                const Text(
                  'Reglas revisadas. Los cambios requieren confirmación.',
                ),
              LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth >= 720
                    ? Row(
                        spacing: 14,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: markdown),
                          SizedBox(width: 292, child: help),
                        ],
                      )
                    : Column(
                        spacing: 14,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [markdown, help],
                      ),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error case final error?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(color: context.brand.error),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgentHelp extends StatefulWidget {
  const _AgentHelp({
    required this.agents,
    required this.busy,
    required this.onStart,
  });

  final Future<List<RulesAgent>> agents;
  final bool busy;
  final Future<void> Function(String agent, String? model) onStart;

  @override
  State<_AgentHelp> createState() => _AgentHelpState();
}

class _AgentHelpState extends State<_AgentHelp> {
  final _customModel = TextEditingController();
  String? _agentId;
  String? _model;
  bool _custom = false;

  @override
  void dispose() {
    _customModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<List<RulesAgent>>(
        future: widget.agents,
        builder: (context, snapshot) {
          final agents = snapshot.data ?? const <RulesAgent>[];
          final agent =
              agents.where((agent) => agent.id == _agentId).firstOrNull ??
              agents.firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                'Ayuda de un agente',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Text(
                'Copia la propuesta del chat al editor para revisarla y aprobarla.',
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator()
              else if (agent == null)
                Text(
                  snapshot.hasError
                      ? 'No se pudieron consultar los agentes.'
                      : 'No hay agentes disponibles.',
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: agent.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Agente'),
                  items: [
                    for (final option in agents)
                      DropdownMenuItem(
                        value: option.id,
                        child: Text(option.name),
                      ),
                  ],
                  onChanged: widget.busy
                      ? null
                      : (id) => setState(() {
                          _agentId = id;
                          _model = null;
                          _custom = false;
                          _customModel.clear();
                        }),
                ),
                DropdownButtonFormField<String>(
                  key: ValueKey(agent.id),
                  initialValue: _model,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Modelo'),
                  items: [
                    const DropdownMenuItem(child: Text('Predeterminado')),
                    for (final model in agent.models.toSet())
                      DropdownMenuItem(
                        value: model,
                        child: Text(model, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: widget.busy
                      ? null
                      : (model) => setState(() => _model = model),
                ),
                if (agent.freeModelEntry)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Escribir otro modelo'),
                    value: _custom,
                    onChanged: widget.busy
                        ? null
                        : (value) => setState(() => _custom = value == true),
                  ),
                if (_custom)
                  TextField(
                    controller: _customModel,
                    enabled: !widget.busy,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Otro modelo'),
                  ),
                FilledButton.icon(
                  onPressed:
                      widget.busy ||
                          (_custom && _customModel.text.trim().isEmpty)
                      ? null
                      : () => widget.onStart(
                          agent.id,
                          _custom ? _customModel.text.trim() : _model,
                        ),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Definir con un agente'),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}
