import '../enums/provider_status.dart';

class IdentityProvider {
  const IdentityProvider(this.id, this.displayName, this.status);

  final String id;
  final String displayName;
  final ProviderStatus status;
}
