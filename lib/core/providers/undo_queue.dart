import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../logging/app_log.dart';

part 'undo_queue.g.dart';

/// How long a delete can be taken back.
const undoWindow = Duration(seconds: 6);

/// How many deletes can be taken back at once: one more closes the oldest.
const maxPendingUndos = 3;

/// Something just deleted that can still be put back.
class PendingUndo {
  const PendingUndo({
    required this.id,
    required this.label,
    required this.restore,
    required this.finish,
    required this.expiresAt,
  });

  final int id;

  /// What its toast says: `Deleted machine orion`.
  final String label;

  /// Puts it back.
  final Future<void> Function() restore;

  /// What's left to do once it can't be taken back (a file set aside,
  /// removed for good); null when the delete is already complete.
  final Future<void> Function()? finish;

  /// When it stops being offered; null while it's held open (the pointer
  /// rests on its toast).
  final DateTime? expiresAt;

  PendingUndo _expiring(DateTime? at) => PendingUndo(
    id: id,
    label: label,
    restore: restore,
    finish: finish,
    expiresAt: at,
  );
}

/// The deletes that can still be undone, oldest first: each is offered for
/// [undoWindow], shown as a toast by the shell.
///
/// The delete itself has already happened when it's offered here, so quitting
/// inside the window loses nothing but the offer.
@Riverpod(keepAlive: true)
class UndoQueue extends _$UndoQueue {
  final _pending = <PendingUndo>[];
  final _timers = <int, Timer>{};
  int _nextId = 0;

  @override
  List<PendingUndo> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
      _timers.clear();
    });
    return const [];
  }

  void _publish() => state = List.unmodifiable(_pending);

  PendingUndo? _take(int id) {
    final i = _pending.indexWhere((p) => p.id == id);
    if (i < 0) return null;
    _timers.remove(id)?.cancel();
    final p = _pending.removeAt(i);
    _publish();
    return p;
  }

  /// Offers to take back what was just deleted: [restore] puts it back;
  /// [finish] runs instead once the offer is over.
  void offer(
    String label, {
    required Future<void> Function() restore,
    Future<void> Function()? finish,
  }) {
    final id = _nextId++;
    _pending.add(
      PendingUndo(
        id: id,
        label: label,
        restore: restore,
        finish: finish,
        expiresAt: DateTime.now().add(undoWindow),
      ),
    );
    _timers[id] = Timer(undoWindow, () => dismiss(id));
    _publish();
    while (_pending.length > maxPendingUndos) {
      dismiss(_pending.first.id);
    }
  }

  /// Puts [id] back.
  Future<void> undo(int id) async {
    final p = _take(id);
    if (p == null) return;
    try {
      await p.restore();
    } catch (e) {
      AppLog.write('undo "${p.label}" failed: $e');
    }
  }

  /// Ends [id]'s offer now.
  void dismiss(int id) {
    final finish = _take(id)?.finish;
    if (finish == null) return;
    unawaited(
      finish().catchError((Object e) => AppLog.write('undo cleanup: $e')),
    );
  }

  /// Keeps [id] offered until [release] (the pointer is on its toast).
  void hold(int id) {
    final i = _pending.indexWhere((p) => p.id == id);
    if (i < 0) return;
    _timers.remove(id)?.cancel();
    _pending[i] = _pending[i]._expiring(null);
    _publish();
  }

  /// Starts [id]'s window again after a [hold].
  void release(int id) {
    final i = _pending.indexWhere((p) => p.id == id);
    if (i < 0 || _pending[i].expiresAt != null) return;
    _pending[i] = _pending[i]._expiring(DateTime.now().add(undoWindow));
    _timers[id] = Timer(undoWindow, () => dismiss(id));
    _publish();
  }
}
