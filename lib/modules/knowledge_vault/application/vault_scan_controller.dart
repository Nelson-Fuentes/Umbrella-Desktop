import '../../../shared/errors/user_message.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/vault_failure.dart';
import '../domain/vault_location.dart';
import '../domain/vault_structure.dart';
import 'vault_scan_gateway.dart';

class VaultScanController extends ChangeNotifier {
  VaultScanController(this.gateway, this.projectId, this.location);

  final VaultScanGateway gateway;
  final String projectId;
  final VaultLocation location;
  StreamSubscription<VaultScanEvent>? _subscription;
  String? _scanId;
  bool _disposed = false;
  bool scanning = true;
  bool cancelling = false;
  bool cancelled = false;
  bool saving = false;
  bool draftRules = false;
  int read = 0;
  int? total;
  String? error;
  VaultStructure? result;
  VaultStructure? inventory;

  void start() {
    _subscription = gateway
        .scan(projectId, location)
        .listen(
          _receive,
          onError: (Object failure) => _finish(userMessage(failure)),
          onDone: () {
            if (scanning) {
              _finish('El reconocimiento terminó sin un resultado.');
            }
          },
        );
  }

  void _receive(VaultScanEvent event) {
    switch (event.kind) {
      case 'scan_started':
        _scanId = event.id;
        if (_disposed || cancelling) unawaited(_cancel());
      case 'scan_progress':
        read = event.read;
        total = event.total;
        inventory = event.structure ?? inventory;
      case 'scan_finished':
        result = event.structure;
        scanning = false;
        cancelled = cancelling;
      case 'scan_cancelled':
        result = event.structure;
        scanning = false;
        cancelled = true;
      case 'scan_failed':
        _finish(
          userMessage(
            VaultFailure.fromCore(
              event.error ?? 'No se pudo reconocer el Vault.',
            ),
          ),
        );
        return;
    }
    if (!_disposed) notifyListeners();
  }

  void _finish(String failure) {
    scanning = false;
    error = failure;
    if (!_disposed) notifyListeners();
  }

  Future<bool> confirm() async {
    final summary = result;
    if (summary == null || saving || cancelled) return false;
    saving = true;
    error = null;
    notifyListeners();
    try {
      await gateway.confirmStructure(
        projectId,
        location,
        summary,
        draftRules: draftRules,
      );
      return true;
    } catch (failure) {
      error = userMessage(failure);
      return false;
    } finally {
      saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void setDraftRules(bool value) {
    draftRules = value;
    notifyListeners();
  }

  void requestCancellation() {
    cancelling = true;
    notifyListeners();
    if (_scanId != null) unawaited(_cancel());
  }

  Future<void> _cancel() async {
    try {
      if (_scanId case final id?) await gateway.cancelScan(id);
    } catch (failure) {
      if (!_disposed) {
        cancelling = false;
        error = userMessage(failure);
        notifyListeners();
      }
    } finally {
      if (_disposed) await _subscription?.cancel();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (!scanning || _scanId != null) {
      unawaited(scanning ? _cancel() : _subscription?.cancel());
    }
    super.dispose();
  }
}
