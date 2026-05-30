import '../../src/cache/cache_policy.dart';
import 'sqlite_ultra_logger.dart';

/// Configuration object passed to [SqliteUltraDatabase.initialize].
///
/// Controls database name, version, cache behaviour, logging level and
/// background execution threshold.
///
/// ```dart
/// const config = SqliteUltraConfig(
///   databaseName: 'my_app.db',
///   version: 3,
///   cachePolicy: CachePolicy.moderate,
///   logLevel: LogLevel.info,
/// );
/// ```
class SqliteUltraConfig {
  /// Creates a [SqliteUltraConfig].
  const SqliteUltraConfig({
    required this.databaseName,
    required this.version,
    this.cachePolicy = CachePolicy.moderate,
    this.logLevel = LogLevel.info,
    this.allowDowngrade = false,
    this.backgroundThreshold = const Duration(milliseconds: 16),
    this.enableWalMode = true,
    this.foreignKeysEnabled = true,
  });

  /// The filename (or absolute path) for the SQLite database.
  ///
  /// If a plain filename is given (e.g. `'app.db'`) the file is placed in the
  /// application documents directory. Absolute paths are used as-is.
  final String databaseName;

  /// Current schema version. Increment this whenever the schema changes to
  /// trigger [MigrationManager.runMigrations].
  final int version;

  /// Cache eviction and TTL policy applied to read queries.
  ///
  /// Defaults to [CachePolicy.moderate] (5 min TTL, 200 entries).
  final CachePolicy cachePolicy;

  /// Minimum log level emitted to the console.
  ///
  /// Set to [LogLevel.nothing] to silence all output in production.
  final LogLevel logLevel;

  /// Whether the package is allowed to downgrade the database version.
  ///
  /// Defaults to `false` to prevent accidental data loss. Set to `true` only
  /// during development.
  final bool allowDowngrade;

  /// Queries whose estimated execution time exceeds this threshold are
  /// automatically routed to a background Dart Isolate so the main thread
  /// (and therefore the UI) is never blocked.
  ///
  /// Defaults to 16 ms (one frame at 60 fps).
  final Duration backgroundThreshold;

  /// Whether WAL (Write-Ahead Logging) mode is enabled on the SQLite file.
  ///
  /// WAL mode greatly improves concurrent read/write performance.
  /// Defaults to `true`.
  final bool enableWalMode;

  /// Whether `PRAGMA foreign_keys = ON` is applied on every connection.
  ///
  /// Enabling this enforces referential integrity at the database level.
  /// Defaults to `true`.
  final bool foreignKeysEnabled;

  @override
  String toString() => 'SqliteUltraConfig('
      'db: $databaseName, '
      'v: $version, '
      'cache: $cachePolicy, '
      'log: $logLevel'
      ')';
}
