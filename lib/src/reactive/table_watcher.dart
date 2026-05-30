import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../core/sqlite_ultra_logger.dart';
import 'change_event.dart';

/// Publishes [ChangeEvent]s whenever a table is mutated through sqlite_ultra.
///
/// Each table gets its own [BehaviorSubject] so new subscribers immediately
/// receive the most recent event (which may be an [ChangeType.initial] event
/// to trigger the first data load).
///
/// [BaseTable] calls [notifyChange] after every successful write, and
/// [ReactiveTableMixin] listens via [watch].
class TableWatcher {
  /// Creates a [TableWatcher].
  TableWatcher({required SqliteUltraLogger logger}) : _logger = logger;

  final SqliteUltraLogger _logger;

  // One BehaviorSubject per table name.
  final Map<String, BehaviorSubject<ChangeEvent>> _subjects = {};

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Emits [event] to all subscribers watching [event.tableName].
  ///
  /// If no subscribers exist yet for the table, the event is buffered by the
  /// [BehaviorSubject] and delivered to the next subscriber.
  void notifyChange(ChangeEvent event) {
    _logger.debug(
      'TableWatcher: ${event.tableName} → ${event.type.name}',
    );
    _subjectFor(event.tableName).add(event);
  }

  /// Returns a [Stream] of [ChangeEvent]s for [tableName].
  ///
  /// The stream is a hot [BehaviorSubject] — new subscribers immediately
  /// receive the last emitted event.
  Stream<ChangeEvent> watch(String tableName) =>
      _subjectFor(tableName).stream;

  /// Returns a merged [Stream] of events from multiple tables.
  ///
  /// Useful for watching queries that span several tables via JOINs.
  Stream<ChangeEvent> watchMultiple(List<String> tableNames) {
    assert(tableNames.isNotEmpty, 'tableNames must not be empty');
    return MergeStream(tableNames.map(watch));
  }

  /// Sends an [ChangeType.initial] event to all currently tracked tables,
  /// forcing all active watchers to refresh.
  void invalidateAll() {
    for (final entry in _subjects.entries) {
      notifyChange(
        ChangeEvent(tableName: entry.key, type: ChangeType.initial),
      );
    }
  }

  /// Closes all streams and releases resources.
  ///
  /// Called by [SqliteUltraDatabase.close].
  void dispose() {
    for (final subject in _subjects.values) {
      subject.close();
    }
    _subjects.clear();
    _logger.debug('TableWatcher disposed.');
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  BehaviorSubject<ChangeEvent> _subjectFor(String tableName) =>
      _subjects.putIfAbsent(tableName, BehaviorSubject.new);
}
