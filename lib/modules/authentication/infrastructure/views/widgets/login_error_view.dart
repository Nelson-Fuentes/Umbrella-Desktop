import 'package:material_ui/material_ui.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/status_chip.dart';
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
  Widget build(BuildContext context) => Notice(
    tone: failure == LoginFailure.missingGithubClientId
        ? StatusTone.warning
        : StatusTone.error,
    title: switch (failure) {
      LoginFailure.denied => 'El inicio de sesión no se completó',
      LoginFailure.expired => 'El código expiró',
      LoginFailure.providerUnavailable => 'No pudimos conectar con GitHub',
      LoginFailure.missingGithubClientId =>
        'Configura UMBRELLA_GITHUB_CLIENT_ID para iniciar sesión con GitHub.',
      LoginFailure.secureStorageUnavailable =>
        'No pudimos guardar la sesión. Desbloquea el almacén seguro e inténtalo de nuevo.',
    },
    actions: [
      IconAction(
        label: 'Reintentar',
        icon: Icons.refresh,
        filled: true,
        onPressed: onRetry,
      ),
    ],
  );
}
