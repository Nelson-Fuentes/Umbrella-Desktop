import '../../../../shared/errors/user_message.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/dialog_frame.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_card.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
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
      builder: (context) => DialogFrame(
        title: rules.reviewed ? 'Cambiar reglas revisadas' : 'Aprobar reglas',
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
      Notice.show(
        context,
        title: 'Reglas guardadas.',
        tone: StatusTone.success,
      );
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
          widget.projectId,
          merge,
          content,
          synchronized: synchronized,
        ),
        agentHelp: (proposal) => _AgentHelp(
          agents: _agents,
          busy: _busy,
          onStart: (agent, model) async {
            try {
              final chat = await gateway.startAgentRulesChat(
                widget.projectId,
                agent,
                model,
                proposal(),
              );
              if (mounted) widget.onOpenChat(chat);
            } catch (error) {
              if (mounted) Notice.show(context, title: userMessage(error));
            }
          },
        ),
      ),
    );
    if (!mounted || result == null) return;
    Notice.show(
      context,
      title: result == RulesLinkOutcome.linked
          ? 'Archivos de agentes vinculados.'
          : 'Copias de las reglas sincronizadas.',
      tone: StatusTone.success,
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = userMessage(error));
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
        backgroundColor: context.palette.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'Reglas del Vault',
              subtitle: rules != null
                  ? 'Organiza las carpetas, los tipos de nota y los enlaces. '
                        'Las reglas propias del Vault tienen prioridad sobre las de SDD Umbrella.'
                  : null,
              actions: [
                if (widget.agentRulesGateway case final gateway?
                    when rules != null)
                  IconAction(
                    label: 'Reglas de los agentes',
                    icon: Icons.rule,
                    onPressed: _busy ? null : () => _mergeAgentRules(gateway),
                  ),
                IconAction(
                  label: 'Cerrar editor',
                  icon: Icons.close,
                  onPressed: _busy ? null : widget.onClose,
                ),
                if (rules != null)
                  ValueListenableBuilder(
                    valueListenable: _editor,
                    builder: (context, value, _) => Tooltip(
                      message: 'Guardar reglas',
                      child: FilledButton.icon(
                        onPressed:
                            _busy ||
                                value.text.trim().isEmpty ||
                                (value.text == rules.content &&
                                    !rules.draft &&
                                    !rules.isDefault)
                            ? null
                            : () => _save(rules),
                        icon: const Icon(Icons.check),
                        label: const Text('Guardar reglas'),
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: switch (snapshot.connectionState) {
                ConnectionState.waiting when rules == null => Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WorkspaceLayout.dialogWidth,
                    ),
                    child: const Padding(
                      padding: WorkspaceLayout.pagePadding,
                      child: StateCard.loading(
                        title: 'Cargando reglas del Vault…',
                      ),
                    ),
                  ),
                ),
                _ when snapshot.hasError => Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WorkspaceLayout.dialogWidth,
                    ),
                    child: Padding(
                      padding: WorkspaceLayout.pagePadding,
                      child: StateCard.error(
                        title: 'No se pudieron leer las reglas.',
                        message: userMessage(snapshot.error!),
                        actions: [
                          FilledButton(
                            onPressed: () => setState(() => _loading = _read()),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _ when rules == null => Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WorkspaceLayout.dialogWidth,
                    ),
                    child: const Padding(
                      padding: WorkspaceLayout.pagePadding,
                      child: StateCard.empty(
                        title: 'Configurar la base de conocimiento',
                        message: 'Vincula el Vault para editar sus reglas.',
                      ),
                    ),
                  ),
                ),
                _ => _body(context, rules),
              },
            ),
          ],
        ),
      );
    },
  );

  Widget _body(BuildContext context, VaultRules rules) {
    final markdown = SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.controlGap,
        children: [
          Row(
            spacing: WorkspaceLayout.controlGap,
            children: [
              Expanded(child: Text(rules.path, style: BrandTypography.code)),
              const StatusChip(label: 'Markdown'),
            ],
          ),
          const Divider(height: 1),
          TextField(
            controller: _editor,
            enabled: !_busy,
            minLines: 14,
            maxLines: 14,
            style: BrandTypography.code,
            decoration: const InputDecoration(
              labelText: 'Reglas de estructura',
            ),
          ),
        ],
      ),
    );
    final help = _AgentHelp(agents: _agents, busy: _busy, onStart: _startChat);
    return SingleChildScrollView(
      padding: WorkspaceLayout.pagePadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WorkspaceLayout.maxWidth),
          child: Column(
            spacing: WorkspaceLayout.sectionGap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rules.isDefault || rules.draft)
                Notice(
                  tone: rules.draft ? StatusTone.warning : StatusTone.neutral,
                  title: rules.draft
                      ? 'Propuesta pendiente de aprobación'
                      : 'Este Vault aún no tiene reglas propias',
                  message:
                      'Se aplican las reglas de SDD Umbrella hasta que apruebes las tuyas.',
                ),
              if (rules.reviewed)
                const Notice(
                  compact: true,
                  tone: StatusTone.neutral,
                  title:
                      'Reglas revisadas. Los cambios requieren confirmación.',
                ),
              LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth >= 720
                    ? Row(
                        spacing: WorkspaceLayout.sectionGap,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: markdown),
                          SizedBox(width: 292, child: help),
                        ],
                      )
                    : Column(
                        spacing: WorkspaceLayout.sectionGap,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [markdown, help],
                      ),
              ),
              if (_busy)
                const LinearProgressIndicator(
                  minHeight: WorkspaceLayout.progressHeight,
                ),
              if (_error case final error?) Notice(title: error),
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
  Widget build(BuildContext context) => SurfaceCard(
    child: FutureBuilder<List<RulesAgent>>(
      future: widget.agents,
      builder: (context, snapshot) {
        final agents = snapshot.data ?? const <RulesAgent>[];
        final agent =
            agents.where((agent) => agent.id == _agentId).firstOrNull ??
            agents.firstOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.controlGap,
          children: [
            Text('Ayuda de un agente', style: BrandTypography.sectionTitle),
            Text(
              'Copia la propuesta del chat al editor para revisarla y aprobarla.',
              style: BrandTypography.caption.copyWith(
                color: context.palette.muted,
              ),
            ),
            if (snapshot.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator(
                minHeight: WorkspaceLayout.progressHeight,
              )
            else if (agent == null)
              Notice(
                compact: true,
                tone: snapshot.hasError ? StatusTone.error : StatusTone.neutral,
                title: snapshot.hasError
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
                    widget.busy || (_custom && _customModel.text.trim().isEmpty)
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
  );
}
