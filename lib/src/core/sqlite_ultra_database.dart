import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:synchronized/synchronized.dart';

import '../background/background_executor.dart';
import '../cache/query_cache.dart';
import '../migration/migration_manager.dart';
import '../reactive/table_watcher.dart';
import '../table/base_table.dart';
import '../table/table_definition.dart';
import '../table/table_registry.dart';
import 'sqlite_ultra_config.dart';
import 'sqlite_ultra_exception.dart';
import 'sqlite_ultra_logger.dart';

/// The central entry-point for all sqlite_ultra database operations.
///
/// This is a process-wide singleton. Obtain the shared instance with the
/// default constructor, which always returns the same object:
///
/// ```dart
/// final db = SqliteUltraDatabase();
/// ```
///
/// **Lifecycle:**
/// 1. Call [initialize] once (typically in `main()`) before any DB work.
/// 2. Access tables via [table], e.g. `db.table<UsersTable>('users')`.
/// 3. Call [close] when the app is shutting down or in tests.
class SqliteUltraDatabase {
  // ─── Singleton ─────────────────────────────────────────────────────────────

  SqliteUltraDatabase._internal();

  static final SqliteUltraDatabase _instance =
      SqliteUltraDatabase._internal();

  /// Returns the process-wide singleton instance.
  factory SqliteUltraDatabase() => _instance;

  // ─── Private state ─────────────────────────────────────────────────────────

  Database? _db;
  late SqliteUltraConfig _config;
  late MigrationManager _migrationManager;
  late QueryCache _queryCache;
  late BackgroundExecutor _backgroundExecutor;
  late TableWatcher _tableWatcher;
  late TableRegistry _tableRegistry;
  late SqliteUltraLogger _logger;

  bool _isInitialized = false;
  final _initLock = Lock();

  // ─── Public accessors ──────────────────────────────────────────────────────

  /// Whether [initialize] has been called successfully.
  bool get isInitialized => _isInitialized;

  /// The raw sqflite [Database] handle.
  ///
  /// Prefer using the typed table accessors via [table] instead of touching
  /// this directly.
  Database get rawDatabase {
    _assertInitialized();
    return _db!;
  }

  /// The active [QueryCache] instance.
  QueryCache get cache {
    _assertInitialized();
    return _queryCache;
  }

  /// The active [TableWatcher] instance.
  TableWatcher get watcher {
    _assertInitialized();
    return _tableWatcher;
  }

  /// The active [BackgroundExecutor] instance.
  BackgroundExecutor get executor {
    _assertInitialized();
    return _backgroundExecutor;
  }

  /// The active [SqliteUltraLogger] instance.
  SqliteUltraLogger get logger {
    _assertInitialized();
    return _logger;
  }

  // ─── Initialization ────────────────────────────────────────────────────────

  /// Initialises the database, applies pending migrations, and warms up
  /// internal sub-systems.
  ///
  /// **Must be awaited before any other database call.**
  ///
  /// ```dart
  /// void main() async {
  ///   WidgetsFlutterBinding.ensureInitialized();
  ///   await SqliteUltraDatabase().initialize(
  ///     config: const SqliteUltraConfig(databaseName: 'app.db', version: 1),
  ///     tables: [UsersTable().definition],
  ///   );
  ///   runApp(const MyApp());
  /// }
  /// ```
  Future<void> initialize({
    required SqliteUltraConfig config,
    required List<TableDefinition> tables,
  }) async {
    // Guard against double-initialisation with a lock so concurrent callers
    // only run the setup once.
    await _initLock.synchronized(() async {
      if (_isInitialized) return;

      _config = config;
      _logger = SqliteUltraLogger(config.logLevel);
      _tableRegistry = TableRegistry();
      _migrationManager = MigrationManager(
        tables: tables,
        logger: _logger,
      );
      _queryCache = QueryCache(
        policy: config.cachePolicy,
        logger: _logger,
      );
      _tableWatcher = TableWatcher(logger: _logger);
      _backgroundExecutor = BackgroundExecutor(
        threshold: config.backgroundThreshold,
        logger: _logger,
      );

      try {
        final dbPath = await _resolveDatabasePath(config.databaseName);
        _logger.info('Opening database at: $dbPath');

        _db = await openDatabase(
          dbPath,
          version: config.version,
          onCreate: (db, version) async {
            _logger.info('Creating initial schema (version $version)');
            await _migrationManager.createSchema(db);
            if (config.enableWalMode) await _applyWalMode(db);
            if (config.foreignKeysEnabled) await _enableForeignKeys(db);
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            _logger.info('Upgrading schema: v$oldVersion → v$newVersion');
            await _migrationManager.runMigrations(db, oldVersion, newVersion);
          },
          onDowngrade: (db, oldVersion, newVersion) async {
            if (config.allowDowngrade) {
              _logger.warn(
                'Downgrading schema: v$oldVersion → v$newVersion',
              );
              await _migrationManager.runDowngrade(
                db,
                oldVersion,
                newVersion,
              );
            } else {
              throw const SqliteUltraException(
                'Database downgrade is not allowed. '
                'Set SqliteUltraConfig.allowDowngrade = true to enable.',
              );
            }
          },
          onOpen: (db) async {
            if (config.enableWalMode) await _applyWalMode(db);
            if (config.foreignKeysEnabled) await _enableForeignKeys(db);
          },
        );

        await _backgroundExecutor.initialize(_db!);
        _isInitialized = true;
        _logger.info('sqlite_ultra initialised successfully ✅');
      } catch (e, stack) {
        _logger.error('Failed to initialise sqlite_ultra', e, stack);
        rethrow;
      }
    });
  }

  // ─── Table access ──────────────────────────────────────────────────────────

  /// Returns a fully-wired [BaseTable] subclass for the given [tableName].
  ///
  /// The table instance is fetched from [TableRegistry] and then injected
  /// with all runtime dependencies (database handle, cache, watcher, etc.).
  ///
  /// ```dart
  /// final users = db.table<UsersTable>('users');
  /// final allUsers = await users.findAll();
  /// ```
  T table<T extends BaseTable>(String tableName) {
    _assertInitialized();
    final t = _tableRegistry.get<T>(tableName);
    t.inject(
      db: _db!,
      cache: _queryCache,
      watcher: _tableWatcher,
      executor: _backgroundExecutor,
      logger: _logger,
    );
    return t;
  }

  /// Registers a [BaseTable] factory so it can be retrieved via [table].
  ///
  /// This is called automatically by generated code. You should not need to
  /// call this manually unless you are writing a custom table without code
  /// generation.
  void registerTable<T extends BaseTable>(String name, T Function() factory) {
    _tableRegistry.register<T>(name, factory);
  }

  // ─── Transactions ──────────────────────────────────────────────────────────

  /// Executes [action] inside a single SQLite transaction.
  ///
  /// If [action] throws, the transaction is automatically rolled back.
  /// On success it is committed.
  ///
  /// ```dart
  /// await db.transaction((txn) async {
  ///   await txn.execute('INSERT INTO orders ...');
  ///   await txn.execute('UPDATE inventory ...');
  /// });
  /// ```
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action,
  ) async {
    _assertInitialized();
    return _db!.transaction(action);
  }

  // ─── Lifecycle ─────────────────────────────────────────────────────────────

  /// Safely closes the database, disposes all sub-systems, and resets the
  /// singleton so [initialize] can be called again (useful in tests).
  Future<void> close() async {
    if (!_isInitialized) return;
    _logger.info('Closing sqlite_ultra database…');
    await _backgroundExecutor.dispose();
    await _db?.close();
    _queryCache.clear();
    _tableWatcher.dispose();
    _isInitialized = false;
    _logger.info('Database closed.');
  }

  // ─── Utilities ─────────────────────────────────────────────────────────────

  /// Returns cache hit-rate and other diagnostic information as a [Map].
  Map<String, Object> diagnostics() {
    _assertInitialized();
    final stats = _queryCache.stats;
    return {
      'database': _config.databaseName,
      'version': _config.version,
      'cacheSize': stats.size,
      'cacheMaxSize': stats.maxSize,
      'cacheHits': stats.hits,
      'cacheMisses': stats.misses,
      'cacheHitRate': '${(stats.hitRate * 100).toStringAsFixed(1)}%',
    };
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  Future<String> _resolveDatabasePath(String name) async {
    // ':memory:' is a special sqflite/SQLite keyword — return as-is.
    if (name == ':memory:') return name;
    if (p.isAbsolute(name)) return name;
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, name);
  }

  Future<void> _applyWalMode(Database db) async {
    await db.execute('PRAGMA journal_mode=WAL;');
    _logger.debug('WAL mode enabled.');
  }

  Future<void> _enableForeignKeys(Database db) async {
    await db.execute('PRAGMA foreign_keys=ON;');
    _logger.debug('Foreign key enforcement enabled.');
  }

  void _assertInitialized() {
    if (!_isInitialized) throw const DatabaseNotInitializedException();
  }
}
