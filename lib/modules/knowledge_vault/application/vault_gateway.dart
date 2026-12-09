import '../domain/vault_location.dart';

abstract interface class VaultGateway {
  Future<void> linkExistingRepository(String projectId, VaultLocation location);
  Future<void> linkSameRepository(String projectId, String path);
}
