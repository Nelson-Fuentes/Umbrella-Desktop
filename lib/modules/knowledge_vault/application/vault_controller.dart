import '../../../shared/errors/user_message.dart';

import 'package:flutter/foundation.dart';

import '../domain/vault_location.dart';
import 'vault_gateway.dart';

class VaultController extends ChangeNotifier {
  VaultController(this._gateway, this.projectId);

  final VaultGateway _gateway;
  final String projectId;
  bool busy = false;
  String? error;
  bool _disposed = false;

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Future<bool> link(VaultLocation location) =>
      _link(() => _gateway.linkExistingRepository(projectId, location));

  Future<bool> linkSameRepository(String path) =>
      _link(() => _gateway.linkSameRepository(projectId, path));

  Future<bool> _link(Future<void> Function() operation) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } catch (failure) {
      error = userMessage(failure);
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
