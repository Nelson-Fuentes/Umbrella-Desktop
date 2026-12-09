import '../domain/vault_location.dart';
import '../domain/vault_structure.dart';

abstract interface class VaultScanGateway {
  Stream<VaultScanEvent> scan(String projectId, VaultLocation location);
  Future<VaultStructure?> cancelScan(String scanId);
  Future<VaultStructure?> getSavedStructure(String projectId);
  Future<void> confirmStructure(
    String projectId,
    VaultLocation location,
    VaultStructure structure, {
    required bool draftRules,
  });
}
