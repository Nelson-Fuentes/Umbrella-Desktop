import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/typography.dart';
import '../../application/agent_rules_gateway.dart';
import 'symlink_fallback_dialog.dart';

class RulesMergeDialog extends StatefulWidget {
  const RulesMergeDialog({
    super.key,
    required this.load,
    required this.save,
    required this.agentHelp,
  });

  final Future<RulesMerge> Function() load;
  final Future<RulesLinkOutcome> Function(RulesMerge, String, bool) save;
  final Widget Function(String Function() proposal) agentHelp;

  @override
  State<RulesMergeDialog> createState() => _RulesMergeDialogState();
}

class _RulesMergeDialogState extends State<RulesMergeDialog> {
  final _editor = TextEditingController();
  late Future<RulesMerge> _loading;
  bool _busy = false;
  bool _showAgent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loading = _load();
  }

  Future<RulesMerge> _load() async {
    final merge = await widget.load();
    if (mounted) _editor.text = merge.proposed;
    return merge;
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<void> _approve(RulesMerge merge) async {
    final content = _editor.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      var result = await widget.save(merge, content, false);
      if (!mounted) return;
      if (result == RulesLinkOutcome.symlinkUnsupported) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => SymlinkFallbackDialog(
            primary: merge.primary,
            secondary: merge.secondary,
          ),
        );
        if (!mounted || confirmed != true) return;
        result = await widget.save(merge, content, true);
      }
      if (mounted) Navigator.of(context).pop(result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<RulesMerge>(
    future: _loading,
    builder: (context, snapshot) {
      final merge = snapshot.data;
      return PopScope(
        canPop: !_busy,
        child: AlertDialog(
          title: const Text('Mezclar las reglas del Vault'),
          content: SizedBox(
            width: 1060,
            child: SingleChildScrollView(
              child: merge == null
                  ? snapshot.hasError
                        ? Text(snapshot.error.toString())
                        : const LinearProgressIndicator()
                  : _body(merge),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            if (snapshot.hasError)
              TextButton(
                onPressed: () => setState(() => _loading = _load()),
                child: const Text('Reintentar'),
              ),
            if (merge != null)
              FilledButton.icon(
                onPressed: _busy ? null : () => _approve(merge),
                icon: const Icon(Icons.check),
                label: const Text('Aprobar y vincular'),
              ),
          ],
        ),
      );
    },
  );

  Widget _body(RulesMerge merge) {
    final existing = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _preview('AGENTS.md', merge.agents ?? 'Sin contenido propio'),
        _preview('CLAUDE.md', merge.claude ?? 'Sin contenido propio'),
      ],
    );
    final defaults = _preview('SDD Umbrella', merge.defaults);
    final proposal = TextField(
      controller: _editor,
      enabled: !_busy,
      minLines: 10,
      maxLines: 12,
      style: const TextStyle(fontFamily: BrandTypography.monospace),
      decoration: const InputDecoration(labelText: 'Resultado propuesto'),
    );
    return Column(
      spacing: 14,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Reglas de lectura y escritura para los agentes.'),
        if (merge.agents != null || merge.claude != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.warning_amber),
              title: Text(
                merge.diverged
                    ? 'AGENTS.md y CLAUDE.md tienen contenido distinto.'
                    : 'Ya existen reglas. Revisa la propuesta antes de aprobarla.',
              ),
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 760
              ? Row(
                  spacing: 12,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: existing),
                    Expanded(child: defaults),
                    Expanded(flex: 2, child: proposal),
                  ],
                )
              : Column(
                  spacing: 12,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [existing, defaults, proposal],
                ),
        ),
        ListTile(
          leading: const Icon(Icons.link),
          title: Text('${merge.secondary} → ${merge.primary}'),
          subtitle: const Text(
            'El enlace hará que ambos nombres compartan el mismo archivo.',
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy
                ? null
                : () => setState(() => _showAgent = !_showAgent),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Ajustar con un agente'),
          ),
        ),
        if (_showAgent && !_busy) widget.agentHelp(() => _editor.text),
        if (_error case final error?)
          Semantics(liveRegion: true, child: Text(error)),
      ],
    );
  }

  Widget _preview(String title, String text) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 160),
            child: SingleChildScrollView(
              child: SelectableText(
                text,
                style: const TextStyle(fontFamily: BrandTypography.monospace),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
