import '../../../../shared/errors/user_message.dart';

import '../../domain/vault_failure.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../application/vault_template_gateway.dart';

enum _Starter { karpathy, empty }

class VaultTemplatePage extends StatefulWidget {
  const VaultTemplatePage({
    super.key,
    required this.gateway,
    required this.projectId,
    required this.path,
    required this.onCreated,
    this.repositoryUrl,
  });

  /// Repositorio recién creado que se agrega como submódulo al crear el Vault.
  final String? repositoryUrl;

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
      final url = widget.repositoryUrl;
      final useTemplate = starter == _Starter.karpathy;
      if (url == null) {
        await widget.gateway.createVault(
          widget.projectId,
          widget.path,
          useTemplate: useTemplate,
        );
      } else {
        await widget.gateway.createVaultInRepository(
          widget.projectId,
          url,
          widget.path,
          useTemplate: useTemplate,
        );
      }
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _unavailable =
            starter == _Starter.karpathy &&
            failure is VaultFailure &&
            failure.code == 'template_unavailable';
        if (!_unavailable) _error = userMessage(failure);
      });
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.palette;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'Vault nuevo',
              subtitle: '¿Con qué parte el Vault?',
              leading: [
                IconAction(
                  label: 'Atrás',
                  icon: Icons.arrow_back,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (_busy)
              const LinearProgressIndicator(
                minHeight: WorkspaceLayout.progressHeight,
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: WorkspaceLayout.pagePadding,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WorkspaceLayout.maxWidth,
                    ),
                    child: Column(
                      spacing: WorkspaceLayout.sectionGap,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'La plantilla solo aplica a un Vault nuevo.',
                          style: BrandTypography.body.copyWith(
                            color: colors.muted,
                          ),
                        ),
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
                        if (_error case final error?)
                          Notice(title: error, tone: StatusTone.error),
                        const Divider(height: 1),
                        Wrap(
                          spacing: WorkspaceLayout.controlGap,
                          runSpacing: WorkspaceLayout.controlGap,
                          alignment: WrapAlignment.end,
                          children: [
                            if (_unavailable)
                              OutlinedButton(
                                onPressed: () => _create(_Starter.empty),
                                child: const Text('Continuar sin plantilla'),
                              )
                            else
                              IconAction(
                                label: 'Crear el Vault',
                                icon: Icons.check,
                                compact: true,
                                filled: true,
                                onPressed: _busy
                                    ? null
                                    : () => _create(_starter),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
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
          (
            _Starter.karpathy,
            'Plantilla de Karpathy para Obsidian',
            'Estructura lista para un wiki mantenido por agentes.',
          ),
          (
            _Starter.empty,
            'Vault vacío',
            'Solo la configuración inicial de Obsidian.',
          ),
        ])
          SurfaceCard(
            padding: EdgeInsets.zero,
            highlighted: _starter == value,
            child: RadioListTile<_Starter>(
              value: value,
              selected: _starter == value,
              enabled: !_busy,
              title: Text(title),
              subtitle: Text(description),
            ),
          ),
        if (_unavailable)
          Notice(
            title: 'La plantilla de Karpathy no está disponible ahora.',
            message: 'El Vault sigue sin crearse.',
            tone: StatusTone.warning,
            actions: [
              IconAction(
                label: 'Reintentar',
                icon: Icons.refresh,
                compact: true,
                onPressed: () => _create(_Starter.karpathy),
              ),
            ],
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
        style: ChatTypography.section.copyWith(color: context.palette.muted),
      ),
      SurfaceCard(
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
    ],
  );

  Widget _entry(String name, IconData icon, {bool nested = false}) => Padding(
    padding: EdgeInsetsDirectional.only(start: nested ? 16 : 0),
    child: Row(
      spacing: 8,
      children: [
        Icon(icon, size: 18),
        Expanded(child: Text(name)),
      ],
    ),
  );
}
