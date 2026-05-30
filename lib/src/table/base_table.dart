import 'package:sqflite/sqflite.dart';

import '../background/background_executor.dart';
import '../cache/query_cache.dart';
import '../core/sqlite_ultra_logger.dart';
import '../model/base_model.dart';
import '../model/model_mapper.dart';
import '../query/query_builder.dart';
import '../query/typed_query.dart';
import '../reactive/change_event.dart';
import '../reactive/table_watcher.dart';
import 'table_definition.dart';

/// Abstract base class for all generated (and manually written) table classes.
///
/// Subclasses must implement:
/// - [tableName] — the SQLite table name.
/// - [definition] — the full [TableDefinition] used for migrations.
/// - [fromMap] — deserialise a raw `Map<String, dynamic>` row into `T`.
/// - [toMap]   — serialise `T` into a `Map<String, dynamic>` for writes.
///
/// Runtime dependencies ([db], [cache], [watcher], etc.) are injected by
/// [SqliteUltraDatabase.table] via [inject] — do not call [inject] yourself.
///
/// ```dart
/// class UsersTable extends BaseTable<User> {
///   @override String get tableName => 'users';
///   @override TableDefinition get definition => ...;
///   @override User fromMap(Map<String, dynamic> m) => User.fromMap(m);
///   @override Map<String, dynamic> toMap(User u) => u.toMap();
/// }
/// ```
abstract class BaseTable<T extends BaseModel> implements ModelMapper<T> {
  // ─── Injected dependencies ─────────────────────────────────────────────────

  late Database _db;
  late QueryCache _cache;
  late TableWatcher _tableWatcher;
  late BackgroundExecutor _executor;
  late SqliteUltraLogger _logger;
  bool _injected = false;

  /// The raw sqflite [Database] handle.
  Database get db => _db;

  /// The shared [QueryCache].
  QueryCache get cache => _cache;

  /// The shared [TableWatcher].
  TableWatcher get tableWatcher => _tableWatcher;

  /// The shared [BackgroundExecutor].
  BackgroundExecutor get executor => _executor;

  /// The package-level logger.
  SqliteUltraLogger get logger => _logger;

  // ─── Abstract interface ────────────────────────────────────────────────────

  /// The SQLite table name.
  String get tableName;

  /// Full structural description used by the migration system.
  TableDefinition get definition;

  // ─── ModelMapper implementation ───────────────────────────────────────────

  @override
  T fromMap(Map<String, dynamic> map);

  @override
  Map<String, dynamic> toMap(T model);

  // ─── Injection ─────────────────────────────────────────────────────────────

  /// Injects runtime dependencies.  Called automatically by
  /// [SqliteUltraDatabase.table] — do not call this yourself.
  // ignore: use_setters_to_change_properties
  void inject({
    required Database db,
    required QueryCache cache,
    required TableWatcher watcher,
    required BackgroundExecutor executor,
    required SqliteUltraLogger logger,
  }) {
    _db = db;
    _cache = cache;
    _tableWatcher = watcher;
    _executor = executor;
    _logger = logger;
    _injected = true;
  }

  void _assertInjected() {
    assert(
      _injected,
      'BaseTable ($tableName) has not been injected. '
      'Obtain it via SqliteUltraDatabase().table<T>() instead of '
      'constructing it directly.',
    );
  }

  // ─── CRUD operations ───────────────────────────────────────────────────────

  /// Returns all rows in the table, unordered.
  Future<List<T>> findAll() async {
    _assertInjected();
    return _cachedQuery(
      query: QueryBuilder<T>(tableName: tableName, mapper: this).build(),
    );
  }

  /// Returns the row with the given [id], or `null` if not found.
  Future<T?> findById(dynamic id) async {
    _assertInjected();
    final results = await _cachedQuery(
      query: QueryBuilder<T>(tableName: tableName, mapper: this)
          .where(definition.primaryKeyColumns.first.name, id)
          .build(),
    );
    return results.isEmpty ? null : results.first;
  }

  /// Inserts [model] and returns the new row-id.
  Future<int> insert(T model) async {
    _assertInjected();
    final id = await _db.insert(tableName, toMap(model));
    _invalidate();
    _logger.debug('INSERT into $tableName → id=$id');
    return id;
  }

  /// Updates [model] (matched by its primary key) and returns the number of
  /// rows affected.
  Future<int> update(T model) async {
    _assertInjected();
    final pkCol = definition.primaryKeyColumns.first.name;
    final count = await _db.update(
      tableName,
      toMap(model),
      where: '$pkCol = ?',
      whereArgs: [_pkValue(model)],
    );
    _invalidate(type: ChangeType.update);
    _logger.debug('UPDATE $tableName (pk=${_pkValue(model)}) → $count rows');
    return count;
  }

  /// Deletes the row with the given primary key [id].
  ///
  /// Returns the number of rows deleted.
  Future<int> deleteById(dynamic id) async {
    _assertInjected();
    final pkCol = definition.primaryKeyColumns.first.name;
    final count = await _db.delete(
      tableName,
      where: '$pkCol = ?',
      whereArgs: [id],
    );
    _invalidate(type: ChangeType.delete);
    _logger.debug('DELETE from $tableName pk=$id → $count rows');
    return count;
  }

  /// Inserts all [models] in a single batch for maximum throughput.
  Future<void> insertAll(List<T> models) async {
    _assertInjected();
    final batch = _db.batch();
    for (final m in models) {
      batch.insert(tableName, toMap(m));
    }
    await batch.commit(noResult: true);
    _invalidate();
    _logger.debug('BATCH INSERT into $tableName: ${models.length} rows');
  }

  /// Updates all [models] in a single batch.
  Future<void> updateAll(List<T> models) async {
    _assertInjected();
    final pkCol = definition.primaryKeyColumns.first.name;
    final batch = _db.batch();
    for (final m in models) {
      batch.update(
        tableName,
        toMap(m),
        where: '$pkCol = ?',
        whereArgs: [_pkValue(m)],
      );
    }
    await batch.commit(noResult: true);
    _invalidate(type: ChangeType.update);
    _logger.debug('BATCH UPDATE $tableName: ${models.length} rows');
  }

  /// Deletes all rows in the table.
  ///
  /// Returns the number of rows deleted.
  Future<int> deleteAll() async {
    _assertInjected();
    final count = await _db.delete(tableName);
    _invalidate(type: ChangeType.delete);
    _logger.debug('DELETE ALL from $tableName → $count rows');
    return count;
  }

  // ─── Count ─────────────────────────────────────────────────────────────────

  /// Returns the total row count, optionally filtered by a [TypedQuery].
  Future<int> count({TypedQuery<T>? query}) async {
    _assertInjected();
    String sql;
    List<dynamic> args;

    if (query != null) {
      final full = query.toSqlString();
      final whereIdx = full.toUpperCase().indexOf('WHERE');
      sql = whereIdx == -1
          ? 'SELECT COUNT(*) FROM $tableName'
          : 'SELECT COUNT(*) FROM $tableName ${full.substring(whereIdx)}';
      args = query.bindingArgs;
    } else {
      sql = 'SELECT COUNT(*) FROM $tableName';
      args = const [];
    }

    final result = await _db.rawQuery(sql, args);
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ─── Upsert ────────────────────────────────────────────────────────────────

  /// Inserts [model] or replaces it if a conflicting row exists.
  Future<int> upsert(T model) async {
    _assertInjected();
    final id = await _db.insert(
      tableName,
      toMap(model),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _invalidate();
    _logger.debug('UPSERT into $tableName → id=$id');
    return id;
  }

  // ─── Query builder shortcut ────────────────────────────────────────────────

  /// Returns a fresh [QueryBuilder] scoped to this table.
  QueryBuilder<T> query() =>
      QueryBuilder<T>(tableName: tableName, mapper: this);

  // ─── Raw query ─────────────────────────────────────────────────────────────

  /// Executes a [TypedQuery] and returns the list of results.
  Future<List<T>> executeQuery(TypedQuery<T> q) async {
    _assertInjected();
    return _cachedQuery(query: q);
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  Future<List<T>> _cachedQuery({required TypedQuery<T> query}) async {
    final key = _cache.generateKey(query.toSqlString(), query.bindingArgs);
    final cached = _cache.get<List<T>>(key);
    if (cached != null) return cached;

    final rows = await _executor.execute(
      query.toSqlString(),
      query.bindingArgs,
    );
    final items = rows.map(fromMap).toList();
    _cache.set(key, items);
    return items;
  }

  void _invalidate({ChangeType type = ChangeType.insert}) {
    _cache.invalidateTable(tableName);
    _tableWatcher.notifyChange(
      ChangeEvent(tableName: tableName, type: type),
    );
  }

  dynamic _pkValue(T model) {
    final map = toMap(model);
    return map[definition.primaryKeyColumns.first.name];
  }
}
