import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../application/vault_template_gateway.dart';

enum _Starter { karpathy, empty }

class VaultTemplatePage extends StatefulWidget {
  const VaultTemplatePage({
    super.key,
    required this.gateway,
    required this.projectId,
    required this.path,
    required this.onCreated,
  });

  final VaultTemplateGateway gateway;
  final String projectId;
  final String path;
  final VoidCallback onCreated;

  @override
  State<VaultTemplatePage> createState() => _VaultTemplatePageState();
}

class _VaultTemplatePageState extends State<VaultTemplatePage> {
  _Starter _starter = _Starter.karpathy;
  bool _busy = false;
  bool _unavailable = false;
  String? _error;

  Future<void> _create(_Starter starter) async {
    if (_busy) return;
    setState(() {
      _starter = starter;
      _busy = true;
      _unavailable = false;
      _error = null;
    });
    try {
      await widget.gateway.createVault(
        widget.projectId,
        widget.path,
        useTemplate: starter == _Starter.karpathy,
      );
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _unavailable = starter == _Starter.karpathy &&
            failure.toString().contains('template_unavailable:');
        if (!_unavailable) _error = failure.toString();
      });
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: context.brand.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: 44,
          title: const Text('Umbrella'),
          actions: const [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Center(child: Text('Base de conocimiento')),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                spacing: 16,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Vault nuevo',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '¿Con qué parte el Vault?',
                    style: theme.textTheme.headlineLarge,
                  ),
                  const Text('La plantilla solo aplica a un Vault nuevo.'),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final options = _options(context);
                      final preview = _preview(context);
                      if (constraints.maxWidth < 680) {
                        return Column(
                          spacing: 18,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [options, preview],
                        );
                      }
                      return Row(
                        spacing: 18,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: options),
                          Expanded(flex: 5, child: preview),
                        ],
                      );
                    },
                  ),
                  if (_busy) const LinearProgressIndicator(),
                  if (_error case final error?)
                    Semantics(liveRegion: true, child: Text(
                      error, style: TextStyle(color: context.brand.error),
                    )),
                  const Divider(height: 1),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      IconAction(
                        label: 'Atrás',
                        icon: Icons.arrow_back,
                        compact: true,
                        onPressed: _busy ? null : () => Navigator.of(context).pop(),
                      ),
                      if (_unavailable)
                        TextButton(
                          onPressed: () => _create(_Starter.empty),
                          child: const Text('Continuar sin plantilla'),
                        )
                      else
                        IconAction(
                          label: 'Crear el Vault',
                          icon: Icons.check,
                          compact: true,
                          filled: true,
                          onPressed: _busy ? null : () => _create(_starter),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _options(BuildContext context) => RadioGroup<_Starter>(
    groupValue: _starter,
    onChanged: (value) {
      if (_busy || value == null) return;
      setState(() {
        _starter = value;
        _unavailable = false;
        _error = null;
      });
    },
    child: Column(
      spacing: 8,
      children: [
        for (final (value, title, description) in const [
          (_Starter.karpathy, 'Plantilla de Karpathy para Obsidian',
            'Estructura lista para un wiki mantenido por agentes.'),
          (_Starter.empty, 'Vault vacío',
            'Solo la configuración inicial de Obsidian.'),
        ])
          Card(
            margin: EdgeInsets.zero,
            child: RadioListTile<_Starter>(
              value: value,
              selected: _starter == value,
              enabled: !_busy,
              title: Text(title),
              subtitle: Text(description),
            ),
          ),
        if (_unavailable)
          Card(
            margin: EdgeInsets.zero,
            child: Semantics(
              liveRegion: true,
              child: ListTile(
                leading: Icon(Icons.error_outline, color: context.brand.error),
                title: const Text('La plantilla de Karpathy no está disponible ahora.'),
                subtitle: const Text('El Vault sigue sin crearse.'),
                trailing: IconAction(
                  label: 'Reintentar',
                  icon: Icons.refresh,
                  compact: true,
                  onPressed: () => _create(_Starter.karpathy),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _preview(BuildContext context) => Column(
    spacing: 8,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Contenido inicial',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 8,
            children: [
              _entry(widget.path, Icons.folder_outlined),
              _entry('.obsidian/', Icons.folder_outlined, nested: true),
              if (_starter == _Starter.karpathy) ...[
                for (final folder in ['output/', 'raw/', 'wiki/'])
                  _entry(folder, Icons.folder_outlined, nested: true),
                for (final file in ['CLAUDE.md', 'README.md'])
                  _entry(file, Icons.description_outlined, nested: true),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  Widget _entry(String name, IconData icon, {bool nested = false}) => Padding(
    padding: EdgeInsetsDirectional.only(start: nested ? 16 : 0),
    child: Row(
      spacing: 8,
      children: [Icon(icon, size: 18), Expanded(child: Text(name))],
    ),
  );
}
