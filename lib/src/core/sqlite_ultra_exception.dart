/// Base exception thrown by the sqlite_ultra package.
///
/// All sub-classes extend this so callers can catch everything with a single
/// `on SqliteUltraException` handler, or catch individual sub-types for more
/// granular error handling.
///
/// ```dart
/// try {
///   await db.users.insert(user);
/// } on QueryException catch (e) {
///   log('Bad SQL: ${e.sql}');
/// } on MigrationException catch (e) {
///   log('Migration failed: $e');
/// } on SqliteUltraException catch (e) {
///   log('Generic DB error: $e');
/// }
/// ```
class SqliteUltraException implements Exception {
  /// Creates a [SqliteUltraException].
  const SqliteUltraException(
    this.message, {
    this.cause,
    this.originalStackTrace,
  });

  /// Human-readable description of what went wrong.
  final String message;

  /// The underlying error that caused this exception (if any).
  final Object? cause;

  /// The stack trace captured at the point the original error was thrown.
  final StackTrace? originalStackTrace;

  @override
  String toString() => 'SqliteUltraException: $message'
      '${cause != null ? '\nCaused by: $cause' : ''}';
}

// ─── Sub-types ───────────────────────────────────────────────────────────────

/// Thrown when a migration fails or cannot be applied.
class MigrationException extends SqliteUltraException {
  /// Creates a [MigrationException].
  const MigrationException(super.message, {super.cause});
}

/// Thrown when query building or execution fails.
class QueryException extends SqliteUltraException {
  /// Creates a [QueryException].
  const QueryException(
    super.message, {
    required this.sql,
    super.cause,
  });

  /// The SQL string that caused the exception.
  final String sql;

  @override
  String toString() => 'QueryException: $message\nSQL: $sql'
      '${cause != null ? '\nCaused by: $cause' : ''}';
}

/// Thrown when a cache operation fails.
class CacheException extends SqliteUltraException {
  /// Creates a [CacheException].
  const CacheException(super.message, {super.cause});
}

/// Thrown when a background isolate operation fails.
class IsolateException extends SqliteUltraException {
  /// Creates an [IsolateException].
  const IsolateException(super.message, {super.cause});
}

/// Thrown when the database is accessed before [SqliteUltraDatabase.initialize]
/// has been called.
class DatabaseNotInitializedException extends SqliteUltraException {
  /// Creates a [DatabaseNotInitializedException].
  const DatabaseNotInitializedException()
      : super(
          'SqliteUltraDatabase is not initialised. '
          'Call SqliteUltraDatabase().initialize() before using the database.',
        );
}
