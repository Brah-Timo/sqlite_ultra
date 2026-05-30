import 'package:sqflite/sqflite.dart';

import '../core/sqlite_ultra_exception.dart';
import '../core/sqlite_ultra_logger.dart';
import 'isolate_message.dart';
import 'isolate_runner.dart';

/// Decides whether a query should be executed on the main thread or routed
/// to a background [IsolateRunner], then executes it and returns the rows.
///
/// **Routing heuristics:**
/// - Queries shorter than 500 characters with no JOINs or GROUP BYs →
///   main thread (faster round-trip, no serialisation overhead).
/// - Everything else → a background [IsolateRunner] from the pool.
/// - Callers can override with `forceBackground: true`.
///
/// **Isolate pool:**  [BackgroundExecutor] maintains a pool of
/// [IsolateRunner]s (default 2).  If all runners are busy, the query falls
/// back to the main thread with a warning rather than queuing indefinitely.
class BackgroundExecutor {
  /// Creates a [BackgroundExecutor].
  BackgroundExecutor({
    // ignore: avoid_unused_constructor_parameters
    required Duration threshold,
    required SqliteUltraLogger logger,
    int poolSize = 2,
  })  : _logger = logger,
        _poolSize = poolSize;

  final SqliteUltraLogger _logger;
  final int _poolSize;

  Database? _db;
  final List<IsolateRunner> _pool = [];

  // ─── Lifecycle ─────────────────────────────────────────────────────────────

  /// Spawns the isolate pool and stores the database handle.
  ///
  /// Called automatically by [SqliteUltraDatabase.initialize].
  Future<void> initialize(Database db) async {
    _db = db;
    for (var i = 0; i < _poolSize; i++) {
      final runner = IsolateRunner(id: i, logger: _logger);
      await runner.spawn();
      _pool.add(runner);
    }
    _logger.info(
      'BackgroundExecutor ready with $_poolSize isolate worker(s).',
    );
  }

  /// Kills all isolates and releases resources.
  ///
  /// Called automatically by [SqliteUltraDatabase.close].
  Future<void> dispose() async {
    for (final runner in _pool) {
      runner.dispose();
    }
    _pool.clear();
    _logger.debug('BackgroundExecutor disposed.');
  }

  // ─── Execution ─────────────────────────────────────────────────────────────

  /// Executes [sql] with positional binding [args].
  ///
  /// Returns the raw list of row maps.
  Future<List<Map<String, dynamic>>> execute(
    String sql,
    List<dynamic> args, {
    bool forceBackground = false,
  }) async {
    if (_db == null) {
      throw const SqliteUltraException(
        'BackgroundExecutor has not been initialised.',
      );
    }

    if (!forceBackground && _isLightweightQuery(sql)) {
      _logger.verbose(
        'Execute on MAIN thread: ${_truncate(sql)}',
      );
      return _db!.rawQuery(sql, args.isEmpty ? null : args);
    }

    final runner = _availableRunner();
    if (runner == null) {
      _logger.warn(
        'No available isolate worker — falling back to main thread '
        'for: ${_truncate(sql)}',
      );
      return _db!.rawQuery(sql, args.isEmpty ? null : args);
    }

    _logger.debug(
      'Execute on BACKGROUND isolate #${runner.id}: ${_truncate(sql)}',
    );

    return runner.execute(
      IsolateMessage(
        sql: sql,
        args: args,
        databasePath: _db!.path,
      ),
    );
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  bool _isLightweightQuery(String sql) {
    final upper = sql.toUpperCase();
    return sql.length < 500 &&
        !upper.contains(' JOIN ') &&
        !upper.contains('GROUP BY') &&
        !upper.contains('(SELECT');
  }

  IsolateRunner? _availableRunner() {
    for (final runner in _pool) {
      if (runner.isAvailable) return runner;
    }
    return null;
  }

  String _truncate(String sql) =>
      sql.length > 80 ? '${sql.substring(0, 80)}…' : sql;
}
