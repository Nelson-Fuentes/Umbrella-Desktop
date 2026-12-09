typedef VaultRemoval = ({String location, bool submodule});

abstract interface class VaultRemovalGateway {
  Future<VaultRemoval?> removalPreview(String projectId);
  Future<void> unlink(String projectId, VaultRemoval confirmed);
}
