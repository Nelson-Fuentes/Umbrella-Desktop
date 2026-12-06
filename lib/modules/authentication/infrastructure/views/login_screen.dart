import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/brand_lockup.dart';
import '../../../../shared/widgets/icon_action.dart';
import '../../application/services/login_controller.dart';
import '../../domain/entities/identity_provider.dart';
import 'widgets/device_code_panel.dart';
import 'widgets/login_error_view.dart';
import 'widgets/provider_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.controller,
    this.sessionExpired = false,
  });

  final LoginController controller;
  final bool sessionExpired;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late Future<List<IdentityProvider>> _providers;

  @override
  void initState() {
    super.initState();
    _providers = widget.controller.listProviders();
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _providers = widget.controller.listProviders();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: double.infinity,
              minHeight: (constraints.maxHeight - 96).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const BrandLockup(),
                const SizedBox(height: WorkspaceLayout.loginLockupGap),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: WorkspaceLayout.loginWidth,
                  ),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.brand.surface,
                      borderRadius: WorkspaceLayout.paneRadius,
                      border: Border.all(color: context.brand.outline),
                      boxShadow: [WorkspaceLayout.paneShadow],
                    ),
                    padding: WorkspaceLayout.loginPadding,
                    child: ListenableBuilder(
                      listenable: widget.controller,
                      builder: (context, _) => DefaultTextStyle(
                        style: BrandTypography.body.copyWith(
                          color: context.brand.onSurface,
                        ),
                        child: _content(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content() {
    final controller = widget.controller;
    final challenge = controller.challenge;
    final failure = controller.failure;
    if (challenge != null) {
      return DeviceCodePanel(
        challenge: challenge,
        onOpen: controller.openVerificationUri,
        onCancel: controller.cancel,
        onSimulate: controller.simulateAuthorization,
        polling: controller.polling,
        browserFailed: controller.browserFailed,
      );
    }
    if (failure != null) {
      return LoginErrorView(failure: failure, onRetry: controller.retry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Inicia sesión para continuar',
            style: BrandTypography.loginTitle.copyWith(
              color: context.brand.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Accede con tu proveedor de identidad para entrar a tu workspace de proyectos.',
          style: BrandTypography.body.copyWith(
            color: context.brand.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        if (widget.sessionExpired) ...[
          const SizedBox(height: 8),
          Text(
            'Tu sesión expiró, vuelve a iniciar sesión',
            style: BrandTypography.body.copyWith(
              color: context.brand.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: WorkspaceLayout.loginContentGap),
        FutureBuilder(
          future: _providers,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                children: [
                  const Text('No pudimos cargar los proveedores de identidad.'),
                  IconAction(
                    label: 'Reintentar',
                    icon: Icons.refresh,
                    onPressed: () =>
                        setState(() => _providers = controller.listProviders()),
                  ),
                ],
              );
            }
            final providers = snapshot.data;
            if (providers == null) {
              return const LinearProgressIndicator(
                semanticsLabel: 'Cargando proveedores',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final provider in providers)
                  ProviderButton(
                    provider: provider,
                    busy: controller.busy,
                    onPressed: () => controller.start(provider.id),
                  ),
                if (controller.busy)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Preparando inicio de sesión',
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: WorkspaceLayout.loginContentGap),
        Row(
          spacing: WorkspaceLayout.gap,
          children: [
            Expanded(child: Divider(color: context.brand.outline)),
            Text(
              'próximamente',
              style: BrandTypography.caption.copyWith(
                color: context.brand.onSurfaceVariant,
              ),
            ),
            Expanded(child: Divider(color: context.brand.outline)),
          ],
        ),
        for (final label in ['Google', 'correo y contraseña']) ...[
          const SizedBox(height: WorkspaceLayout.loginContentGap),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              disabledForegroundColor: context.brand.onSurfaceVariant,
              disabledBackgroundColor: context.brand.surfaceContainerHighest,
              shape: const RoundedRectangleBorder(
                borderRadius: WorkspaceLayout.actionRadius,
              ),
              side: BorderSide(color: context.brand.outline),
              minimumSize: const Size(0, WorkspaceLayout.actionHeight),
            ),
            onPressed: null,
            child: Text('Continuar con $label'),
          ),
        ],
        const SizedBox(height: WorkspaceLayout.loginContentGap),
        Text(
          'El inicio de sesión es independiente del proveedor: hoy es GitHub, y a futuro se podrán sumar más sin cambiar tu acceso actual.',
          style: BrandTypography.caption.copyWith(
            color: context.brand.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
