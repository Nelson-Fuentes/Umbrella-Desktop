import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../app/theme/typography.dart';
import '../../../../shared/widgets/brand_lockup.dart';
import '../../application/services/login_controller.dart';
import '../../domain/entities/identity_provider.dart';
import '../../domain/enums/provider_status.dart';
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
    backgroundColor: BrandColors.cream,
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
                const SizedBox(height: 40),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BrandColors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.from(
                            alpha: 0.04,
                            red: 26 / 255,
                            green: 28 / 255,
                            blue: 35 / 255,
                          ),
                          offset: Offset(0, 1),
                          blurRadius: 2,
                        ),
                        BoxShadow(
                          color: Color.from(
                            alpha: 0.06,
                            red: 26 / 255,
                            green: 28 / 255,
                            blue: 35 / 255,
                          ),
                          offset: Offset(0, 8),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 36,
                      vertical: 40,
                    ),
                    child: ListenableBuilder(
                      listenable: widget.controller,
                      builder: (context, _) => DefaultTextStyle(
                        style: BrandTypography.body.copyWith(
                          color: BrandColors.text,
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
            style: BrandTypography.loginTitle.copyWith(color: BrandColors.text),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Accede con tu proveedor de identidad para entrar a tu workspace de proyectos.',
          style: BrandTypography.body.copyWith(color: BrandColors.mutedText),
          textAlign: TextAlign.center,
        ),
        if (widget.sessionExpired) ...[
          const SizedBox(height: 8),
          Text(
            'Tu sesión expiró, vuelve a iniciar sesión',
            style: BrandTypography.body.copyWith(color: BrandColors.mutedText),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 28),
        FutureBuilder(
          future: _providers,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                children: [
                  const Text('No pudimos cargar los proveedores de identidad.'),
                  TextButton(
                    onPressed: () =>
                        setState(() => _providers = controller.listProviders()),
                    child: const Text('Reintentar'),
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
            final comingSoon = providers.where(
              (item) => item.status == ProviderStatus.comingSoon,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final provider in providers.where(
                  (item) => item.status == ProviderStatus.enabled,
                ))
                  ProviderButton(
                    provider: provider,
                    onPressed: controller.busy
                        ? null
                        : () => controller.start(provider.id),
                  ),
                if (controller.busy)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Preparando inicio de sesión',
                  ),
                if (comingSoon.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  Row(
                    spacing: 10,
                    children: [
                      const Expanded(
                        child: SizedBox(
                          height: 1,
                          child: ColoredBox(color: BrandColors.border),
                        ),
                      ),
                      Text(
                        'próximamente',
                        style: BrandTypography.separator.copyWith(
                          color: BrandColors.mutedText,
                        ),
                      ),
                      const Expanded(
                        child: SizedBox(
                          height: 1,
                          child: ColoredBox(color: BrandColors.border),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Column(
                    spacing: 10,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final provider in comingSoon)
                        ProviderButton(provider: provider),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        Text(
          'El inicio de sesión es independiente del proveedor: hoy es GitHub, y a futuro se podrán sumar más sin cambiar tu acceso actual.',
          style: BrandTypography.caption.copyWith(color: BrandColors.mutedText),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
