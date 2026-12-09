import 'package:flutter/foundation.dart';

import '../../../shared/session_note_approval.dart';

typedef ChangeData = Map<String, dynamic>;

abstract interface class SessionChangesGateway {
  Future<List<ChangeData>> changes(String session);
  Future<ChangeData> diff(String session, String path, bool split, int chunk);
  Future<ChangeData> preview(String session, String path, int chunk);
}

class SessionFileChange {
  const SessionFileChange(this.data);
  final ChangeData data;

  String get path => data['path'] as String;
  String get state => data['state'] as String;
  int? get added => data['added'] as int?;
  int? get removed => data['removed'] as int?;
  bool get markdown => data['markdown'] == true;
}

class ChangesController extends ChangeNotifier {
  ChangesController(this.gateway, this.approval);

  final SessionChangesGateway gateway;
  final SessionNoteApproval? approval;
  String? _session;
  String? _project;
  bool _disposed = false;
  bool _pending = false;
  int _generation = 0;
  bool loading = false;
  bool approving = false;
  String? error;
  String? approvalMessage;
  List<SessionFileChange> changes = const [];
  Map<String, SessionDraft> drafts = const {};
  final selected = <String>{};

  void scope(String? project, String? session) {
    if ((_project, _session) == (project, session)) return;
    _generation++;
    loading = false;
    _pending = false;
    _project = project;
    _session = session;
    changes = const [];
    drafts = const {};
    selected.clear();
    error = null;
    approvalMessage = null;
    refresh();
  }

  void changed(String session) {
    if (_session == session) refresh();
  }

  Future<void> refresh() async {
    if (_disposed) return;
    if (loading) {
      _pending = true;
      return;
    }
    final session = _session;
    final project = _project;
    if (session == null || project == null) {
      notifyListeners();
      return;
    }
    final generation = _generation;
    loading = true;
    notifyListeners();
    try {
      final files = (await gateway.changes(
        session,
      )).map(SessionFileChange.new).toList();
      if (_disposed || generation != _generation) return;
      List<SessionDraft> available = const [];
      final candidates = files
          .where((file) => file.markdown && file.state != 'deleted')
          .map((file) => file.path)
          .toList();
      if (approval case final port? when candidates.isNotEmpty) {
        try {
          available = await port.drafts(project, candidates);
        } on Exception {
          // A project can have chat changes without a configured Vault.
        }
      }
      if (!_disposed && generation == _generation) {
        changes = files;
        drafts = {for (final note in available) note.path: note};
        selected.retainAll(drafts.keys);
        error = null;
      }
    } catch (_) {
      if (!_disposed && generation == _generation) {
        error = 'No se pudieron cargar los cambios.';
      }
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
        if (_pending) {
          _pending = false;
          await refresh();
        }
      }
    }
  }

  void select(String path, bool checked) {
    if (checked && drafts.containsKey(path)) {
      selected.add(path);
    } else {
      selected.remove(path);
    }
    notifyListeners();
  }

  void selectAll(bool checked) {
    selected.clear();
    if (checked) selected.addAll(drafts.keys);
    notifyListeners();
  }

  Future<void> approve(
    String session,
    Iterable<String> paths, {
    required bool confirmReviewed,
  }) async {
    final project = _project;
    final port = approval;
    if (project == null || session != _session || port == null || approving) {
      return;
    }
    final ids = paths.map((path) => drafts[path]?.id).nonNulls.toList();
    if (ids.isEmpty) return;
    approving = true;
    notifyListeners();
    try {
      final count = await port.approve(
        project,
        ids,
        confirmReviewed: confirmReviewed,
      );
      if (!_disposed && (_project, _session) == (project, session)) {
        approvalMessage = '$count de ${ids.length} notas aprobadas';
        await refresh();
      }
    } catch (_) {
      if (!_disposed && (_project, _session) == (project, session)) {
        approvalMessage = 'No se pudieron aprobar las notas.';
      }
    } finally {
      approving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
