import '../../../shared/errors/user_facing_failure.dart';

class VaultFailure implements UserFacingFailure {
  const VaultFailure(this.code, this.message);

  factory VaultFailure.fromCore(String message) {
    const prefix = 'template_unavailable:';
    if (message.startsWith(prefix)) {
      return VaultFailure(
        'template_unavailable',
        message.substring(prefix.length).trimLeft(),
      );
    }
    return VaultFailure('vault_unavailable', message);
  }

  final String code;

  @override
  final String message;
}
