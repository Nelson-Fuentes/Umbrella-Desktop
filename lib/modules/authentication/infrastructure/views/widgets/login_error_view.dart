import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../domain/enums/login_failure.dart';

class LoginErrorView extends StatelessWidget {
  const LoginErrorView({
    super.key,
    required this.failure,
    required this.onRetry,
  });

  final LoginFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        switch (failure) {
          LoginFailure.denied => 'El inicio de sesión no se completó',
          LoginFailure.expired => 'El código expiró',
          LoginFailure.providerUnavailable => 'No pudimos conectar con GitHub',
          LoginFailure.missingGithubClientId =>
            'Configura UMBRELLA_GITHUB_CLIENT_ID para iniciar sesión con GitHub.',
          LoginFailure.secureStorageUnavailable =>
            'No pudimos guardar la sesión. Desbloquea el almacén seguro e inténtalo de nuevo.',
        },
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
      const SizedBox(height: 16),
      Center(
        child: IconAction(
          label: 'Reintentar',
          icon: Icons.refresh,
          filled: true,
          onPressed: onRetry,
        ),
      ),
    ],
  );
}
