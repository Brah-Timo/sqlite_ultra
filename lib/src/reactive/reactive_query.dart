import 'dart:async';

import 'package:rxdart/rxdart.dart';
import 'package:sqflite/sqflite.dart';

import '../core/sqlite_ultra_logger.dart';
import '../model/base_model.dart';
import '../query/typed_query.dart';
import 'change_event.dart';
import 'table_watcher.dart';

/// A standalone reactive query that does not require a [BaseTable] instance.
///
/// Use [ReactiveQuery] when you need a one-off reactive stream from a raw
/// [TypedQuery], for example for cross-table aggregations or complex
/// read-only views.
///
/// ```dart
/// final reactiveQuery = ReactiveQuery<User>(
///   db: rawDb,
///   watcher: db.watcher,
///   query: usersQuery,
///   watchedTables: ['users'],
///   logger: db.logger,
/// );
///
/// // Listen:
/// reactiveQuery.stream.listen((users) { … });
///
/// // Dispose when done:
/// reactiveQuery.dispose();
/// ```
class ReactiveQuery<T extends BaseModel> {
  /// Creates a [ReactiveQuery].
  ReactiveQuery({
    required Database db,
    required TableWatcher watcher,
    required TypedQuery<T> query,
    required List<String> watchedTables,
    required SqliteUltraLogger logger,
  })  : _db = db,
        _watcher = watcher,
        _query = query,
        _watchedTables = watchedTables,
        _logger = logger {
    _init();
  }

  final Database _db;
  final TableWatcher _watcher;
  final TypedQuery<T> _query;
  final List<String> _watchedTables;
  final SqliteUltraLogger _logger;

  late final StreamSubscription<List<T>> _subscription;
  final BehaviorSubject<List<T>> _subject = BehaviorSubject();

  // ─── Public API ────────────────────────────────────────────────────────────

  /// The stream of results.  Emits immediately with the current data and then
  /// on every subsequent change to the watched tables.
  Stream<List<T>> get stream => _subject.stream;

  /// The most recently emitted list, or `null` if no data has been loaded yet.
  List<T>? get current => _subject.hasValue ? _subject.value : null;

  /// Whether the stream has been closed.
  bool get isClosed => _subject.isClosed;

  /// Closes the internal subscription and stream.
  void dispose() {
    _subscription.cancel();
    _subject.close();
    _logger.debug('ReactiveQuery disposed (tables: $_watchedTables)');
  }

  // ─── Private ───────────────────────────────────────────────────────────────

  void _init() {
    // Trigger an initial load, then re-query on every change.
    final merged = _watcher.watchMultiple(_watchedTables);

    _subscription = merged
        .startWith(
          ChangeEvent(tableName: _watchedTables.first, type: ChangeType.initial),
        )
        .switchMap((_) => Stream.fromFuture(_query.execute(_db).then((r) => r.items)))
        .distinct(
          (a, b) => a.length == b.length,
        )
        .listen(
          _subject.add,
          onError: _subject.addError,
        );
  }
}
